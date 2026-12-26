#!/usr/bin/env bash
# Bring the Noctalia shell back after it dies, and put the lock screen back if it died
# while the session was locked.
#
# Why this exists: noctalia is the lock screen as well as the bar. Everything started from its
# launcher (Chrome, Steam, the qemu VM, ...) runs inside noctalia's own systemd scope
# (app-niri-noctalia-<pid>.scope), and scopes default to OOMPolicy=stop. So when the kernel
# OOM killer picks one of those apps, systemd stops the whole scope and noctalia goes with it.
# If that happens while locked, niri correctly keeps the session locked (ext-session-lock), but
# nothing is left to draw the password prompt and you can't get back in.
#
# What it does, checking once a second:
#   - follows the running shell (the noctalia process holding the single-instance lock
#     $XDG_RUNTIME_DIR/noctalia-<display>.lock, so `noctalia msg ...` clients don't count)
#     and remembers which binary it is
#   - when the shell disappears, waits 5 s. If nothing else started a shell in that time
#     (noctalia-dev.sh swaps) and niri is still up (not a logout), it respawns that same binary
#     through `niri msg action spawn`. That puts it in a normal app-niri-noctalia-*.scope with
#     niri's environment, the same as spawn-at-startup does. While the session is locked niri
#     drops such requests without an error, so then it starts it as a user service, with the
#     environment the dead shell had
#   - if logind says the session is locked, or the state can't be read, runs
#     `noctalia msg session lock`. niri keeps LockedHint, keeps the session locked after the lock
#     client dies, and accepts a new client in place of the dead one
#   - queues a critical notification and shows it once you've unlocked, so it's the first
#     thing you see when you're back in. Everything is also written to the log below
#
# It never starts the packaged v4 shell (noctalia-qs / `qs`). It restarts the exact binary it
# last saw running. If that one keeps failing (e.g. a broken noctalia-dev.sh build), it falls
# back to the fork's installed build in /usr/local/bin.
#
# Started every minute by cron (run_once_configure-noctalia-watchdog-cron.sh). A flock keeps it
# to one instance, so the cron line does nothing while the watchdog is alive and revives it if it dies.
#
# To run without a shell on purpose: touch $XDG_RUNTIME_DIR/noctalia-watchdog.pause (rm to resume).
# Log: ~/.local/state/noctalia-watchdog.log

set -u

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$UID}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}"
export PATH="/usr/local/bin:/usr/bin:/bin"

DEFAULT_BIN=/usr/local/bin/noctalia   # the fork's `just install`, NOT the noctalia-qs package
RESTART_DELAY=5     # seconds between noticing the shell is gone and respawning it
MAX_DELAY=60        # backoff cap if it keeps dying straight after a restart
STABLE_AFTER=300    # alive this long after a restart = crash loop over, back to RESTART_DELAY
STARTUP_GRACE=60    # niri's spawn-at-startup owns the first launch after login

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}"
LOG="$STATE_DIR/noctalia-watchdog.log"
PENDING="$STATE_DIR/noctalia-watchdog.pending"   # notification text waiting for an unlock
BIN_FILE="$STATE_DIR/noctalia-watchdog.bin"      # binary of the last shell seen running
PAUSE="$XDG_RUNTIME_DIR/noctalia-watchdog.pause"
ENV_FILE="$XDG_RUNTIME_DIR/noctalia-watchdog.env"   # environment of the last shell seen running
NOCTALIA_LOG="${XDG_CACHE_HOME:-$HOME/.cache}/noctalia/noctalia.log"

[ -d "$XDG_RUNTIME_DIR" ] || exit 0   # not logged in at all
mkdir -p "$STATE_DIR"

exec 9>"$XDG_RUNTIME_DIR/noctalia-watchdog.lock"
flock -n 9 || exit 0

log() { printf '%(%F %T)T  %s\n' -1 "$*" >> "$LOG"; }

# ---------------------------------------------------------------- niri

NIRI_PID=""
SESSION_ID=""

# Point NIRI_SOCKET / WAYLAND_DISPLAY at the running niri. Costs nothing while the cached niri
# is still there; only looks it up again after a re-login.
find_niri() {
    if [ -n "$NIRI_PID" ] && [ -d "/proc/$NIRI_PID" ] && [ -S "${NIRI_SOCKET:-}" ]; then
        return 0
    fi
    NIRI_PID=$(systemctl --user show -p MainPID --value niri.service 2>/dev/null)
    if [ -z "$NIRI_PID" ] || [ "$NIRI_PID" = 0 ]; then
        NIRI_PID=""
        return 1
    fi
    local sock name
    for sock in "$XDG_RUNTIME_DIR"/niri.*."$NIRI_PID".sock; do
        [ -S "$sock" ] || continue
        name=${sock##*/niri.}
        export NIRI_SOCKET="$sock"
        export WAYLAND_DISPLAY="${name%."$NIRI_PID".sock}"
        # niri syncs its lock state into this logind session's LockedHint.
        SESSION_ID=$(tr '\0' '\n' < "/proc/$NIRI_PID/environ" 2>/dev/null | sed -n 's/^XDG_SESSION_ID=//p')
        return 0
    done
    NIRI_PID=""
    return 1
}

# 0 = locked, 1 = unlocked, 2 = can't tell
session_locked() {
    local v
    [ -n "$SESSION_ID" ] || return 2
    v=$(loginctl show-session "$SESSION_ID" -p LockedHint --value 2>/dev/null) || return 2
    case $v in
        yes) return 0 ;;
        no) return 1 ;;
        *) return 2 ;;
    esac
}

# ---------------------------------------------------------------- the shell

SHELL_PID=""     # pid of the shell we're following
SHELL_SCOPE=""   # its systemd scope, for reading the cause of death from the journal
SHELL_BIN=""     # its binary, which is what gets restarted

# The shell is the noctalia process holding the single-instance lock. `noctalia msg` clients
# have the same process name but never take that lock.
find_shell() {
    local pid
    for pid in $(pgrep -u "$UID" -x noctalia); do
        if [ -n "$(find "/proc/$pid/fd" -maxdepth 1 -lname "$XDG_RUNTIME_DIR/noctalia-*.lock" -print -quit 2>/dev/null)" ]; then
            echo "$pid"
            return 0
        fi
    done
    return 1
}

still_running() {   # checks the name too, in case the pid was reused
    local comm
    [ -n "$1" ] && { read -r comm < "/proc/$1/comm"; } 2>/dev/null && [ "$comm" = noctalia ]
}

track() {
    local pid=$1 exe cg=""
    exe=$(readlink "/proc/$pid/exe" 2>/dev/null)
    exe=${exe% (deleted)}   # binary replaced on disk by a reinstall: same path
    { read -r cg < "/proc/$pid/cgroup"; } 2>/dev/null
    SHELL_PID=$pid
    SHELL_SCOPE=${cg##*/}
    if [ -n "$exe" ]; then
        SHELL_BIN=$exe
        echo "$exe" > "$BIN_FILE"
    fi
    (umask 077; cat "/proc/$pid/environ" > "$ENV_FILE.new") 2>/dev/null && [ -s "$ENV_FILE.new" ] && mv -f "$ENV_FILE.new" "$ENV_FILE"
    log "following noctalia pid $pid ($exe, $SHELL_SCOPE)"
}

pick_bin() {   # $1 = how many restarts in a row already
    local bin=$SHELL_BIN
    if [ -z "$bin" ] && [ -r "$BIN_FILE" ]; then read -r bin < "$BIN_FILE"; fi
    if [ -z "$bin" ] || [ ! -x "$bin" ] || { [ "$1" -ge 3 ] && [ -x "$DEFAULT_BIN" ]; }; then
        bin=$DEFAULT_BIN
    fi
    echo "$bin"
}

death_cause() {   # $1 = epoch when the shell was last seen alive
    local since="@$(( $1 - 30 ))" victims
    victims=$(journalctl -k -q --since "$since" -o cat 2>/dev/null \
        | sed -n 's/^Out of memory: Killed process [0-9]* (\([^)]*\)).*/\1/p' | sort -u | paste -sd, -)
    if [ -n "$SHELL_SCOPE" ] && journalctl --user -q -u "$SHELL_SCOPE" --since "$since" -o cat 2>/dev/null \
        | grep -q "result 'oom-kill'"; then
        echo "out of memory: the kernel killed ${victims:-a process} inside noctalia's scope, so systemd stopped the whole scope ($SHELL_SCOPE)"
    elif [ -n "$victims" ]; then
        echo "out of memory: the kernel OOM killer killed $victims"
    elif [ -n "$(coredumpctl -q --no-legend list --since "$since" COREDUMP_COMM=noctalia 2>/dev/null)" ]; then
        echo "noctalia crashed (coredumpctl info noctalia)"
    else
        echo "exited for no reason found in the journal (last log: $STATE_DIR/noctalia-before-restart.log)"
    fi
}

start_bin() {   # $1 = binary
    local env=()
    session_locked
    if [ $? -ne 1 ] && [ -s "$ENV_FILE" ]; then
        log "session is locked, where niri ignores spawn requests; starting $1 as a user service"
        mapfile -d '' -t env < "$ENV_FILE"
        systemd-run --user --quiet --collect --unit="noctalia-shell-$RANDOM" \
            -p OOMPolicy=continue -p KillMode=process \
            -- /usr/bin/env -i "${env[@]}" "$1" 9>&-
        return
    fi
    log "respawning $1 through niri"
    timeout 5 niri msg action spawn -- "$1" 9>&-
}

RELOCKED=""

restart_shell() {   # $1 = how many restarts in a row already
    local bin pid="" i
    RELOCKED=""
    bin=$(pick_bin "$1")
    # The new instance starts its own log; keep the dead one's.
    cp -f "$NOCTALIA_LOG" "$STATE_DIR/noctalia-before-restart.log" 2>/dev/null
    if ! start_bin "$bin"; then
        log "could not start $bin"
        return 1
    fi
    for (( i = 0; i < 30; i++ )); do
        sleep 1
        if pid=$(find_shell) && timeout 5 "$bin" msg status >/dev/null 2>&1; then break; fi
        pid=""
    done
    if [ -z "$pid" ]; then
        log "noctalia did not come up within 30 s"
        return 1
    fi
    track "$pid"

    # Lock again unless logind is sure the session is unlocked. If the state can't be read,
    # an extra password prompt is better than being stuck behind a lock with no prompt.
    session_locked
    case $? in
        1) log "session was not locked; leaving it unlocked"; return 0 ;;
        0) log "session is locked with no lock screen; asking noctalia to take the lock over" ;;
        *) log "can't read the session's lock state; locking to be safe" ;;
    esac
    for (( i = 0; i < 3; i++ )); do
        timeout 5 "$bin" msg session lock >/dev/null 2>&1
        sleep 2
        if timeout 5 "$bin" msg status 2>/dev/null | grep -q '"locked": *true'; then
            RELOCKED=1
            log "lock screen is back"
            return 0
        fi
    done
    log "WARNING: noctalia is running but the lock screen did not come back"
    return 0
}

queue_notice() { printf '%s\n' "$*" >> "$PENDING"; }

# Noctalia is the notification server, and a toast behind the lock screen is easy to miss, so
# the notice waits until the shell is up and the session is unlocked.
deliver_notice() {
    [ -s "$PENDING" ] || return 0
    still_running "$SHELL_PID" || return 0
    session_locked
    [ $? -eq 0 ] && return 0
    if timeout 10 notify-send -u critical -t 0 -a "Noctalia watchdog" -i dialog-warning \
        "Noctalia was restarted" "$(< "$PENDING")"$'\n\n'"Log: $LOG"; then
        log "notification shown"
        rm -f "$PENDING"
    fi
}

# ---------------------------------------------------------------- main loop

log "watchdog started (pid $$)"

attempt=0       # restarts in a row without STABLE_AFTER seconds of uptime in between
restarted_at=0
printf -v last_seen '%(%s)T' -1

while :; do
    sleep 1
    if ! find_niri; then   # no niri session yet, or not any more
        SHELL_PID=""
        continue
    fi

    if still_running "$SHELL_PID"; then
        printf -v last_seen '%(%s)T' -1
        if (( attempt > 0 && last_seen - restarted_at >= STABLE_AFTER )); then attempt=0; fi
        deliver_notice
        continue
    fi

    if pid=$(find_shell); then
        track "$pid"
        continue
    fi

    # No shell is running. Leave it alone while paused, and right after login, when niri's
    # spawn-at-startup is about to start one.
    [ -e "$PAUSE" ] && continue
    niri_age=$(ps -o etimes= -p "$NIRI_PID" 2>/dev/null) || continue
    (( niri_age < STARTUP_GRACE )) && continue

    printf -v died_at '%(%s)T' -1
    if [ -n "$SHELL_PID" ]; then
        log "noctalia pid $SHELL_PID is gone"
        SHELL_PID=""
    else
        log "no noctalia shell running under niri pid $NIRI_PID"
    fi

    delay=$(( RESTART_DELAY << attempt ))
    (( delay > MAX_DELAY )) && delay=$MAX_DELAY
    came_back=""
    for (( i = 0; i < delay; i++ )); do
        sleep 1
        if came_back=$(find_shell); then break; fi
        came_back=""
    done
    if [ -n "$came_back" ]; then
        log "a shell came back by itself within ${delay} s; not restarting"
        track "$came_back"
        continue
    fi
    old_niri=$NIRI_PID
    if ! find_niri || [ "$NIRI_PID" != "$old_niri" ]; then
        log "niri went away (logout?); not restarting"
        continue
    fi
    if [ -e "$PAUSE" ]; then
        log "paused; not restarting"
        continue
    fi

    cause=$(death_cause "$last_seen")
    log "cause: $cause"
    printf -v restarted_at '%(%s)T' -1
    if restart_shell "$attempt"; then
        queue_notice "$(printf '%(%H:%M:%S)T' "$died_at") noctalia died ($cause). Restarted $(printf '%(%H:%M:%S)T' -1)${RELOCKED:+ and the lock screen was put back}."
    fi
    (( attempt < 10 )) && (( attempt++ ))
done
