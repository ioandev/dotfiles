#!/bin/bash

set -e

# Noctalia v5 - the native C++/Wayland rewrite. Built from the personal fork's `ioan`
# branch rather than installed from the AUR, because that branch carries local work
# (the card layout, the VM card, the size slider, cpu-bars plugin) that upstream doesn't
# have. `ioan-dev` is the look it had before December 2026. The matching community-plugins
# fork is cloned alongside it and symlinked into Noctalia's "devlocal" plugin source.
#
# AUR alternatives, for reference: `noctalia` (tagged release, currently 5.0.0_beta.3)
# or `noctalia-git` (upstream main). Neither has the fork's commits.
#
# Env overrides: NOCTALIA_REPOS_ROOT, NOCTALIA_REPO, NOCTALIA_PLUGINS_REPO,
#                NOCTALIA_BRANCH, NOCTALIA_PLUGINS_BRANCH, NOCTALIA_JOBS, NOCTALIA_FORCE_BUILD

. /etc/os-release 2>/dev/null || true

BRANCH="${NOCTALIA_BRANCH:-ioan}"
# cpu-bars for the plugin API of Noctalia 5.8; the plugins fork's `ioan` is still for 5.0.
PLUGINS_BRANCH="${NOCTALIA_PLUGINS_BRANCH:-ioan-next}"

# Plugins symlinked from the community-plugins checkout into the devlocal source dir.
# Must match the ids enabled under [plugins] in settings.toml.
DEV_PLUGINS=(cpu-bars)
DEV_PLUGIN_DIR="$HOME/.local/share/noctalia-dev-plugins"

if [[ "$ID" != "manjaro" ]] && [[ "$ID_LIKE" != *"arch"* ]]; then
    echo "Noctalia install is only wired up for Arch-based distros; skipping." >&2
    echo "Build deps for other distros: https://github.com/noctalia-dev/noctalia#dependencies" >&2
    exit 0
fi

# ---------------------------------------------------------------- repo locations

# Checkouts live under <repos-root>/_external. This box uses /repos; other machines keep
# the same tree under ~/Documents/repos.
if [ -n "${NOCTALIA_REPOS_ROOT:-}" ]; then
    REPOS_ROOT="$NOCTALIA_REPOS_ROOT"
elif [ -d /repos ]; then
    REPOS_ROOT=/repos
elif [ -d "$HOME/Documents/repos" ]; then
    REPOS_ROOT="$HOME/Documents/repos"
else
    REPOS_ROOT="$HOME/Documents/repos"
    echo "No repos root found; creating $REPOS_ROOT"
fi

EXTERNAL="$REPOS_ROOT/_external"
REPO="${NOCTALIA_REPO:-$EXTERNAL/noctalia}"
PLUGINS_REPO="${NOCTALIA_PLUGINS_REPO:-$EXTERNAL/community-plugins}"

echo "Using repos root: $REPOS_ROOT"

# The forks' origins use a per-account SSH alias (github-ioandev) defined in ~/.ssh/config.
# Fall back to HTTPS when that alias isn't set up on this machine - clones still work, they
# just can't push until you re-point origin at the SSH URL.
if grep -qs 'Host github-ioandev' "$HOME/.ssh/config"; then
    git_url() { printf 'git@github-ioandev:ioandev/%s.git\n' "$1"; }
else
    git_url() { printf 'https://github.com/ioandev/%s.git\n' "$1"; }
    echo "note: no 'github-ioandev' SSH alias found; cloning over HTTPS (read-only)." >&2
fi

# clone_or_update <target-dir> <github-repo-name> <upstream-url-or-empty> <branch>
clone_or_update() {
    local dir="$1" name="$2" upstream="$3" branch="$4"
    if [ ! -d "$dir/.git" ]; then
        local parent
        parent="$(dirname "$dir")"
        if [ ! -d "$parent" ]; then
            mkdir -p "$parent" 2>/dev/null || { sudo mkdir -p "$parent"; sudo chown "$USER:$USER" "$parent"; }
        fi
        echo "Cloning $name into $dir..."
        git clone "$(git_url "$name")" "$dir"
        [ -n "$upstream" ] && git -C "$dir" remote add upstream "$upstream" 2>/dev/null || true
    else
        echo "$name already present at $dir; fetching..."
        git -C "$dir" fetch --all --prune
    fi
    git -C "$dir" checkout "$branch"
    # Follow the fork. Local commits or edits are never thrown away: then it stays where it is.
    git -C "$dir" merge --ff-only "origin/$branch" || \
        echo "warning: $dir has local work on $branch; using it as it is" >&2
}

# ---------------------------------------------------------------- v4 teardown

# v4 was Quickshell-based (`qs -c noctalia-shell`); v5 ships its own binary and shares no
# config with it. Leaving v4 installed just means a stale shell on $PATH.
for pkg in noctalia-shell noctalia-qs; do
    if pacman -Qq "$pkg" >/dev/null 2>&1; then
        echo "Removing Noctalia v4 package: $pkg"
        sudo pacman -Rns --noconfirm "$pkg" || \
            echo "warning: could not remove $pkg (something may still depend on it)" >&2
    fi
done

# ---------------------------------------------------------------- dev plugins

clone_or_update "$PLUGINS_REPO" "community-plugins" \
    "https://github.com/noctalia-dev/community-plugins.git" "$PLUGINS_BRANCH"

# Noctalia's [[plugins.source]] named "devlocal" points at DEV_PLUGIN_DIR (kind = "path").
# One symlink per plugin, so only the plugins being worked on are exposed - not the whole
# ~30-plugin catalog.
mkdir -p "$DEV_PLUGIN_DIR"
for plugin in "${DEV_PLUGINS[@]}"; do
    if [ -d "$PLUGINS_REPO/$plugin" ]; then
        ln -sfn "$PLUGINS_REPO/$plugin" "$DEV_PLUGIN_DIR/$plugin"
        echo "Linked dev plugin: $plugin -> $PLUGINS_REPO/$plugin"
    else
        echo "warning: no such plugin '$plugin' in $PLUGINS_REPO" >&2
    fi
done

# cpu-bars as Noctalia 5.0 needs it, for the fallback (see noctalia-switch).
if git -C "$PLUGINS_REPO" rev-parse -q --verify origin/ioan:cpu-bars >/dev/null; then
    rm -rf "$DEV_PLUGIN_DIR-5.0"
    mkdir -p "$DEV_PLUGIN_DIR-5.0"
    git -C "$PLUGINS_REPO" archive origin/ioan cpu-bars | tar -x -C "$DEV_PLUGIN_DIR-5.0"
fi

# ---------------------------------------------------------------- storage key

# Encrypts clipboard and notification history where settings.toml says key_source = "file"
# (every profile but `full`). Created once: a new key would make the old history unreadable.
KEY_FILE="$HOME/.local/share/noctalia/storage-key"
if [ ! -s "$KEY_FILE" ]; then
    mkdir -p "$(dirname "$KEY_FILE")"
    (umask 077; od -An -vtx1 -N32 /dev/urandom | tr -d ' \n' > "$KEY_FILE")
fi

# ---------------------------------------------------------------- already installed?

clone_or_update "$REPO" "noctalia" "https://github.com/noctalia-dev/noctalia.git" "$BRANCH"
want="$(git -C "$REPO" rev-parse --short=12 HEAD)"

# It lives in a directory of its own. What was in /usr/local stays as the fallback that
# noctalia-switch and noctalia-guard.service go back to.
ROOT="$HOME/.local/opt/noctalia-calm"
FALLBACK=/usr/local/bin/noctalia

if [ "${NOCTALIA_FORCE_BUILD:-0}" != "1" ]; then
    # Where the fork was built once, it is what runs: a package beside it does not stop updates.
    if [ ! -x "$ROOT/bin/noctalia" ] && pacman -Qqo /usr/bin/noctalia >/dev/null 2>&1; then
        echo "Noctalia comes from a package here; skipping build."
        echo "Re-run with NOCTALIA_FORCE_BUILD=1 to build the fork from source anyway."
        exit 0
    fi
    have="$("$ROOT/bin/noctalia" --version 2>&1 | head -1 || true)"
    if [[ "$have" == *"$want"* && "$have" != *dirty* ]]; then
        echo "Noctalia is up to date ($have); skipping build."
        exit 0
    fi
fi

# ---------------------------------------------------------------- build deps

DEPS=(
    meson gcc just git
    wayland wayland-protocols
    libglvnd freetype2 fontconfig
    cairo pango harfbuzz
    libxkbcommon glib2
    sdbus-cpp libpipewire wireplumber polkit
    pam curl libwebp libjxl libsndfile librsvg
    libsecret libsodium libical
    libqalculate libxml2
    md4c tomlplusplus
    nlohmann-json stb
    jemalloc
)
# Only what is missing, so that a rebuild with nothing to install needs no sudo.
mapfile -t DEPS < <(pacman -T "${DEPS[@]}" || true)
if (( ${#DEPS[@]} )); then
    echo "Installing Noctalia v5 build dependencies: ${DEPS[*]}"
    sudo pacman -S --noconfirm --needed "${DEPS[@]}"
fi

# ---------------------------------------------------------------- build + install

# Half the threads, at the lowest priority, and no more jobs than fit in memory (a job
# takes up to 1.5 GB): the desktop has to stay usable while this runs.
jobs=$(( $(nproc) / 2 ))
fit=$(( $(awk '/MemAvailable/ {print $2}' /proc/meminfo) / 1572864 ))
(( fit < jobs )) && jobs=$fit
(( jobs < 1 )) && jobs=1
jobs="${NOCTALIA_JOBS:-$jobs}"

echo "Building Noctalia (release, $jobs jobs) - this takes a while..."
cd "$REPO"
just configure release
# GCC 16 warns about upstream code (src/theme/material/hct.cpp), and warnings are errors
# there. Without link-time optimisation the build also fits in a small VM.
meson configure build-release -Dwerror=false -Db_lto=false
nice -n 19 meson compile -C build-release -j "$jobs" noctalia noctalia-pam-helper

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
# Earlier versions of this recipe installed with sudo, which left a log only root can write.
rm -f build-release/meson-logs/install-log.txt
DESTDIR="$stage" meson install --no-rebuild -C build-release >/dev/null

if [ ! -x "$FALLBACK" ]; then
    echo "Nothing older here: installing this build to /usr/local as the fallback..."
    sudo "$(command -v just)" install release >/dev/null
fi

echo "Installing Noctalia to $ROOT..."
mkdir -p "$ROOT/bin" "$ROOT/share/noctalia"
rm -rf "$ROOT/share/noctalia/assets.new"
cp -r "$stage/usr/local/share/noctalia/assets" "$ROOT/share/noctalia/assets.new"
rm -rf "$ROOT/share/noctalia/assets"
mv "$ROOT/share/noctalia/assets.new" "$ROOT/share/noctalia/assets"
# The helper that checks the password has to sit beside the binary. Renamed into place, so a
# shell that is running keeps its own copy.
for f in bin/noctalia-pam-helper bin/noctalia; do
    from="$stage/usr/local/$f"
    [ -e "$from" ] || from="$stage/usr/local/libexec/noctalia/${f##*/}"
    install -m755 "$from" "$ROOT/$f.new"
    mv -f "$ROOT/$f.new" "$ROOT/$f"
done
"$ROOT/bin/noctalia" --version

systemctl --user daemon-reload 2>/dev/null || true
systemctl --user enable -q noctalia-guard.service 2>/dev/null || true
if pgrep -u "$UID" -x niri >/dev/null 2>&1; then
    # Goes back by itself if the new build does not come up.
    "$HOME/.local/bin/noctalia-switch" new ||
        echo "warning: still on the previous Noctalia; try 'noctalia-switch new' later (not while locked)" >&2
else
    mkdir -p "$HOME/.local/bin"
    ln -sfn "$ROOT/bin/noctalia" "$HOME/.local/bin/noctalia"
    echo "The next login starts it."
fi
