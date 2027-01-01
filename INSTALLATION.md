# Installation

How to bootstrap these dotfiles on a fresh system. Supported: Manjaro (Arch-based, primary) and PikaOS (Debian-based, **untested**).

## 1. Prerequisites

- `git`, `curl`, `sudo`
- On Manjaro/Arch: an AUR helper — the scripts use both `yay` and `paru`:
  ```bash
  sudo pacman -S --needed base-devel git
  git clone https://aur.archlinux.org/yay.git /tmp/yay && (cd /tmp/yay && makepkg -si)
  yay -S paru
  ```

## 2. Install chezmoi and apply

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply ioandev/dotfiles
```

This will:

1. Generate `~/.config/chezmoi/chezmoi.toml` from `.chezmoi.toml.tmpl` (VS Code diff/merge tooling — no manual setup needed). You'll be asked for a **machine profile** — `full`, `guest`, `server` or `interview`. See [Machine profiles](#machine-profiles) below to choose the right one, preset it non-interactively, or change it later.
2. Apply all dotfiles (`~/.config/niri`, `~/.config/noctalia`, `~/.local/state/noctalia/settings.toml`, `~/.config/hypr`, `~/.zshrc`, etc.).
3. Run the one setup script, `run_onchange_after_machine-setup.sh.tmpl`, which works through `.chezmoidata/machine.yaml` for the profile: system update and podman first, then every plain package in one go, then the **recipes** (`recipes/<name>.sh`) for installs that need more than a package — browsers from the AUR, the Noctalia build, services, crons. Expect sudo prompts; takes a while on first run.


To see exactly what a machine gets — before or after installing — run `./check-packages.sh` from the source directory (`./check-packages.sh guest` previews another profile).

Some templates are hostname-aware (`dot_config/niri/scripts/screens.yml.tmpl` matches hostnames `pikaoslenovo` / `pikaos`, with a fallback). Set your hostname before running `chezmoi apply` if you want a machine-specific config picked up:

```bash
hostnamectl set-hostname <name>
```

## Machine profiles

At init, chezmoi asks for a **machine profile** (a `promptChoiceOnce` in `.chezmoi.toml.tmpl`). The answer is written to `[data] profile` in `~/.config/chezmoi/chezmoi.toml` and drives what gets installed and how a few configs are templated.

| Profile | Use for |
|---|---|
| `full` | A physical / main machine — installs the complete app set |
| `guest` | A VM guest (GNOME Boxes / SPICE / virt-manager) — leaner and VM-aware |
| `server` | The unattended home server. Not installed by hand: `~/Documents/repos/server-local` applies it at the server's first boot |
| `interview` | The disposable VM for interview tasks. Not installed by hand: `~/Documents/interviewvm` applies it when it builds its golden image |
| `laptop` | The laptop. Not installed by hand: `~/Documents/repos/laptop-local` applies it at the laptop's first start |

### Install with a specific profile

Skip the interactive prompt by passing the answer with `--promptChoice` (matched on the prompt text `Machine profile`):

```bash
# Physical / main machine
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply --promptChoice "Machine profile=full" ioandev/dotfiles

# VM guest
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply --promptChoice "Machine profile=guest" ioandev/dotfiles
```

Omit `--promptChoice` to be asked interactively (the plain command in [step 2](#2-install-chezmoi-and-apply)).

### What the profile changes

| Area | `full` | `guest` |
|---|---|---|
| Noctalia color scheme (`.chezmoitemplates/noctalia-settings.toml`; only on a new machine) | Ayu (v5 builtin) | Ember Red (custom palette) |
| SPICE clipboard stack (`recipes/spice-guest-tools.sh`) | — | installed |
| niri `spice-vdagent` autostart (`dot_config/niri/…config.kdl.tmpl`) | — | yes |
| The "VMs" workspace and the **+** in Noctalia's VM card ([below](#virtual-machines)) | yes | — |
| hypridle | left as-is | disabled (`recipes/disable-hypridle-if-enabled.sh`) |
| Package/script groups (`.chezmoidata/machine.yaml`) | `core`, `node`, `dev`, `desktop-base`, `desktop` + `virtualization`, `hardware`, `streaming`, `host-repos`, `home-server-client`, `reading` | `core`, `node`, `dev`, `desktop-base`, `desktop`, `vm-guest` |

The desktop comes in two groups: `desktop-base` is the Noctalia shell and what the niri session needs around it (screenshots, keyring, polkit agent, Dolphin, Chrome); `desktop` is the everyday apps on top.

**`interview`** is a VM guest too: wherever a config asks "is this a VM guest?" it means "does the profile enable the `vm-guest` group", so `interview` gets the SPICE clipboard and no hypridle exactly like `guest`. It keeps the Ayu colors of `full`, and it is the one profile where niri does not show its page of hotkeys at startup (a fresh VM is made for every interview, so every start would be a first start). Its groups are `core`, `node`, `niri-session`, `desktop-base`, `vm-guest` and `interview`: the session without the everyday apps and without `dev`, plus what a C# task needs:

- .NET SDKs 8, 9, 10 and 11 side by side in `/usr/share/dotnet`, from Microsoft's installer (`recipes/dotnet-install-sdks.sh`). The distro packages stop at 10 and their launcher cannot start a newer SDK, so this recipe and the `dotnet-sdk` recipe of `dev` do not go on the same machine.
- `dotnet-ef`, the HTTPS development certificate and a warm NuGet cache of about 3 GB (`recipes/dotnet-interview-tools.sh`; empty its `PACKAGES` list to do without the cache).
- VS Code with the C# extension (`recipes/vscode-csharp.sh`); Rider is not installed, `~/Documents/install-rider.sh` does that on demand.
- Podman's Docker-compatible socket with `DOCKER_HOST` set (`recipes/podman-socket.sh`), `docker-compose`, and the SQL Server, Postgres and Redis images pulled ahead (`recipes/interview-container-images.sh`).

**`laptop`** is a physical machine like `full`, without what is tied to the main PC: it has `core`, `node`, `dev`, `niri-session`, `desktop-base`, `desktop`, `streaming` (screen sharing for calls), `home-server-client` and `reading` (Ioan's Foliate), plus its own `laptop` group:

- `upower`, for Noctalia's battery widget and the keyboard backlight.
- `power-profiles-daemon`, switched on (`recipes/power-profiles-daemon.sh`), for the power profiles in Noctalia's menu.

The lid, suspend and hibernation are not in the dotfiles: `~/Documents/repos/laptop-local` sets them up when it installs the system. hypridle runs as on `full`. Noctalia keeps its history key in a file, as on every profile but `full`.

### What gets installed, and adding a machine type

`.chezmoidata/machine.yaml` is the one place that decides it. A **profile** is a list of **groups**; a group has `packages` (installed together), `recipes` (scripts in `recipes/` for anything needing more than a package) and `files`. There are no `run_once_` scripts: one script, `run_onchange_after_machine-setup.sh.tmpl`, installs the packages and runs the recipes of the profile's groups. A recipe runs once, and again only when its file changes, or for Noctalia when its branch has moved (the hash of its last successful run is kept in `~/.local/state/chezmoi-recipes/<name>`). Files of groups a profile doesn't enable are ignored through a generated block in `.chezmoiignore`.

- **Add an app:** add its package name to a group in `machine.yaml`. Only if it needs extra steps, write `recipes/<app>.sh` and list `<app>` under that group's `recipes:`.
- **Add a machine type:** add a line under `profiles:` naming the groups it wants, and add the name to the `promptChoiceOnce` list in `.chezmoi.toml.tmpl`.
- **Check:** `./check-packages.sh [profile]` prints the resolved groups, packages (installed or missing here), recipes (already ran or still to run here) and files.

### Change the profile later

`profile` uses `promptChoiceOnce`, so a normal `chezmoi init` / `chezmoi apply` won't re-prompt once it's set. To switch:

```bash
# Option A — edit the stored value, then re-apply
$EDITOR ~/.config/chezmoi/chezmoi.toml      # change the: profile = "…"  line
chezmoi apply

# Option B — re-init non-interactively, then apply
chezmoi init --promptChoice "Machine profile=guest"
chezmoi apply
```

Preview what a switch would touch before committing to it with `chezmoi diff`.

### Swap

Every machine gets compressed swap in memory (zram). The sizes are in `.chezmoidata/swap.yaml`, one per
profile: change a number, then `chezmoi apply` on that machine. The laptop's hibernation file is separate;
its installer makes it.

### Extras

Apps that no machine gets by itself: they are in the `extras` profile of `machine.yaml`, which no machine
uses. Run these from the source directory:

```bash
./install-extra.sh              # list them, and which are installed here
./install-extra.sh anki steam   # install these
```

Or pick them from a list: `./install-extra-custom.sh` writes `extras-to-install.md` with a box per app that
is not installed here. Tick some, `- [x]`, and run it again: it installs those and removes the file.

Both install the packages, run the recipes and put the files in place. Taking an app off a profile does
not uninstall it where it already is.

### Ioan's Foliate

The e-book reader is on `full` and `laptop` only (the `reading` group). `recipes/ioans-foliate.sh` clones
`ioandev/foliate` on its `ioans-foliate` branch to `/repos/foliate` if `/repos` exists, else to
`~/Documents/repos/foliate`, builds it, and installs it for the user in `~/.local`, without sudo. An existing
checkout is fast-forwarded; local work in it is kept.

chezmoi runs a recipe again only when its file changes. After pushing to the fork, put the new commit in `WANT`
at the top of the recipe and push that: the other machines then get it with `chezmoi update`. Or run
`~/.local/share/chezmoi/recipes/ioans-foliate.sh` there.

## 3. First-time niri setup

The packages and recipes in `machine.yaml` install supporting pieces (xwayland-satellite, screencast portal, dolphin) and Noctalia itself, but **niri and the rest of the session bits are not installed by any script**. On Manjaro:

```bash
sudo pacman -S --needed niri swww gammastep \
    grim slurp swappy wl-clipboard playerctl \
    hypridle hyprlock
```

Noctalia itself **is** scripted — `recipes/noctalia.sh` does the whole thing:

- Picks a repos root: `/repos` if it exists, else `~/Documents/repos` (override with `NOCTALIA_REPOS_ROOT`).
  Checkouts land in `<root>/_external/`.
- Clones the `ioandev/noctalia` fork on `ioan` (the card layout; `ioan-dev` is the look before it) and
  `ioandev/community-plugins` on `ioan-next`, and fast-forwards them on later runs.
- Symlinks the dev plugins (`cpu-bars`) into `~/.local/share/noctalia-dev-plugins/`, which is the
  `devlocal` plugin source declared under `[plugins]` in `settings.toml`.
- Installs build deps, builds Noctalia and installs it to `~/.local/opt/noctalia-calm`, with the link
  `~/.local/bin/noctalia`. Whatever is in `/usr/local` stays as the fallback (a machine without one gets a
  second copy there).
- Starts it, and enables `noctalia-guard.service`, which goes back to the fallback if the new one crashes,
  freezes, or eats memory or CPU. By hand: `noctalia-switch old | new | status`.
- Removes the v4 packages (`noctalia-shell`, `noctalia-qs`).

It **skips the build** if that copy is already built from the branch's current commit, or if Noctalia comes
from a package. Force with `NOCTALIA_FORCE_BUILD=1`. After a push to `ioan`, `chezmoi update` on the other
machines builds it again: the setup script looks up that branch on GitHub (`FOLLOWS` in
`run_onchange_after_machine-setup.sh.tmpl`) and runs the recipe when it has moved. Without a network it
leaves things as they are. The look before December 2026: `noctalia-switch old` where 5.0 was installed before; it uses
`~/.local/share/noctalia-switch/settings-5.0.toml`.

Both forks push over the `github-ioandev` SSH alias from `~/.ssh/config`; without that alias the script
clones over HTTPS, which is read-only until you re-point `origin`.

### Virtual machines

Only with the `virtualization` group (profile `full`):

- The first workspace is called **VMs** and is for virtual machines. A VM window always opens there; any
  other app opened there goes to the second workspace. A window you move there yourself stays, and so do
  floating ones, such as password prompts. This takes a named workspace and a window rule in niri's config,
  and `~/.config/niri/scripts/vm-workspace.py`, which niri starts.
- **+** at the end of Noctalia's VM card lists the VMs without a window. It starts the one you pick and opens
  it with `~/.local/bin/vm-console`. Grey means they are all open. It comes from `vm_opener` under
  `[widget.vms]`, and is not there on machines without `vm-console`.
- <kbd>Win</kbd>+<kbd>Delete</kbd> goes between the host and the VM used last, <kbd>Alt</kbd>+<kbd>1</kbd>…<kbd>9</kbd>
  to a VM by number, oldest first, and <kbd>Alt</kbd>+<kbd>0</kbd> back.

### The session packages

What each is for (all referenced by `~/.config/niri/config.kdl`):

| Package | Role |
|---|---|
| `niri` | The compositor itself |
| `noctalia` (v5, built from source — see above) | Bar, launcher (`Mod+Space`), control center (`Mod+S`), volume/brightness OSD, lock trigger |
| `swww` | Wallpaper daemon (placed in backdrop) |
| `polkit-gnome` (`desktop` group in `machine.yaml`) | Polkit auth agent, spawned at startup — needed for password prompts, e.g. ejecting fstab-mounted drives |
| `hypridle` / `hyprlock` | Idle daemon + lock screen (configs in `~/.config/hypr/`) |
| `gammastep` | Night-light (`gammastep-indicator` at startup) |
| `grim`, `slurp`, `swappy`, `wl-clipboard` | Screenshot keybinds (`Mod+Shift+S`, `Mod+Print`) |
| `playerctl` | Media keys |

Then:

1. **Log out and pick the "niri" session** in your display manager (GDM/SDDM), or run `niri-session` from a TTY.
2. **Adjust monitor outputs.** `~/.config/niri/config.kdl` hardcodes `DP-1` (3440x1440@165) and `HDMI-A-1` (1920x1080). List your outputs with `niri msg outputs` and edit the `output` blocks to match. Edit via chezmoi so changes survive re-apply:
   ```bash
   chezmoi edit ~/.config/niri/config.kdl
   chezmoi apply
   ```
3. **Reload config**: niri live-reloads `config.kdl` on save. Validate with `niri validate`.
4. **Set a wallpaper**: `swww img <path>`.

### Are you setting up a VM guest?

If this machine is a VM guest (GNOME Boxes / SPICE) — i.e. you picked the `guest` profile at init:

```bash
sudo pacman -S niri kitty        # kitty is the terminal Mod+Return opens
```

The clipboard stack (spice-vdagent, xwayland-satellite, wl-clipboard, xclip, clipnotify + the `spice-vdagentd` service) is installed automatically by `recipes/spice-guest-tools.sh` (`vm-guest` group) — it only runs on the `guest` profile. The niri config (guest profile) autostarts `spice-vdagent` and `clipboard-bridge.sh`, giving clipboard sync in both directions.

The `guest` profile automatically adds this to `~/.config/niri/config.kdl` (don't add it by hand — the file is chezmoi-managed and hand edits get overwritten on apply):

```kdl
spawn-at-startup "spice-vdagent"
```

That gives host↔guest clipboard sync: vdagent binds the Xwayland display (xwayland-satellite bridges X11↔Wayland clipboards). Log out/in to the niri session and test copy/paste both directions.

### Key bindings to know

- `Mod+Space` — launcher
- `Mod+S` — control center
- `Mod+Comma` — noctalia settings
- `Mod+E` — Dolphin file manager
- `Mod+O` — overview
- `Mod+Shift+Escape` — full hotkey overlay
- `Mod+Shift+E` / `Ctrl+Alt+Delete` — quit niri
- `Mod+Delete` — escape hatch when a fullscreen app inhibits shortcuts

Keyboard layout is `gb` — change in the `input.keyboard.xkb` block if needed.

### Noctalia v5 config layout

v5 is a native C++/Wayland shell (v4 was Quickshell-based). Its config lives in two layers,
and only some of it belongs under chezmoi:

| Path | What it is | Tracked |
|---|---|---|
| `~/.local/state/noctalia/settings.toml` | The layer the settings GUI writes. Overrides everything below it. | **the shared part** (`.chezmoitemplates/noctalia-settings.toml`) |
| `~/.config/noctalia/palettes/*.json` | Custom color palettes, ported from the v4 `colorschemes/` dir | **yes** |
| `~/.config/noctalia/*.toml` | Optional hand-authored declarative config; every `*.toml` here is merged alphabetically | no — not used by this setup |
| `~/.local/state/noctalia/` (everything else) | Clipboard history, notification history, cloned plugin repos, telemetry id, caches | no (`.chezmoiignore`) |
| `~/.config/niri/noctalia.kdl`, `~/.config/kitty/themes/noctalia.conf` | Generated by Noctalia's builtin theme templates on every scheme change | no (seeded once via `create_`) |

`settings.toml` is the GUI-written layer, so chezmoi merges into it instead of replacing it
(`private_dot_local/private_state/private_noctalia/modify_settings.toml`, which lists the keys). The
colour scheme, the wallpapers, the bar's colour and size, the plugin locations and everything per
monitor stay as each machine has them. The rest comes from `.chezmoitemplates/noctalia-settings.toml`:
to keep a change made in the UI, write it there, or the next `chezmoi apply` takes it back.
(`chezmoi re-add` does not work on this file.)

Handy IPC verbs (the v4 `qs -c noctalia-shell ipc call <target> <method>` form is gone):

```bash
noctalia msg panel-toggle launcher     # or: control-center
noctalia msg settings-toggle
noctalia msg session lock              # lock | suspend | logout | reboot | shutdown
noctalia msg config-reload             # live-reload settings.toml, no restart
noctalia msg --help                    # full verb list
```

## 4. Post-install checks

- `chezmoi doctor` — sanity check.
- Run `chezmoi apply` again if a recipe failed mid-way (state is per-recipe; completed ones won't re-run).
- To force one recipe to re-run: `rm ~/.local/state/chezmoi-recipes/<name>` and apply. Do not delete the whole folder: an empty one makes every recipe run again.

## Known issues

See [README.md](README.md) — notably Android Studio on niri/Wayland needs a window rule plus `-Dawt.toolkit.name=WLToolkit`.
