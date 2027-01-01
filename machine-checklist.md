# Machine checklist

Generated 2027-01-01 from `.chezmoidata/machine.yaml`. ✅ = chezmoi installs / runs it on that profile; empty = not on that profile. The `extras` column is what no machine gets by itself (`./install-extra.sh`). Package names for: **arch**.

Rows are in the order machine-setup works: first the recipes that run before packages, then packages, then recipes, then group-only files.

| Group | Type | Item | extras | full | guest | interview | laptop | server |
|---|---|---|:---:|:---:|:---:|:---:|:---:|:---:|
| core | recipe (before packages) | `system-update` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe (before packages) | `podman` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | htop |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | zip |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | unzip |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | yq |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | zellij |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | github-cli |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | python |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | python-pip |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | package | podman-docker |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| dev | package | clang |  | ✅ | ✅ |  | ✅ |  |
| dev | package | maven |  | ✅ | ✅ |  | ✅ |  |
| dev | package | go |  | ✅ | ✅ |  | ✅ |  |
| dev | package | apache |  | ✅ | ✅ |  | ✅ |  |
| dev | package | openssl |  | ✅ | ✅ |  | ✅ |  |
| dev | package | pkgconf |  | ✅ | ✅ |  | ✅ |  |
| dev | package | libsoup3 |  | ✅ | ✅ |  | ✅ |  |
| dev | package | webkit2gtk-4.1 |  | ✅ | ✅ |  | ✅ |  |
| dev | package | gitleaks |  | ✅ | ✅ |  | ✅ |  |
| dev | package | libva-utils |  | ✅ | ✅ |  | ✅ |  |
| dev | package (AUR) | python312 |  | ✅ | ✅ |  | ✅ |  |
| dev | package (AUR) | visual-studio-code-bin |  | ✅ | ✅ |  | ✅ |  |
| desktop-base | package | kitty |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package | alacritty |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package | grim |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package | slurp |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package | swappy |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package | wl-clipboard |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package | gnome-keyring |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package | libsecret |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package | polkit-gnome |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | package (AUR) | xwayland-satellite |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop | package | filelight |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gimp |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gnome-clocks |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gparted |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gpu-screen-recorder |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | xournalpp |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | vlc |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | ffmpeg |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gst-libav |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gst-plugins-base |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gst-plugins-good |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gst-plugins-bad |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | gst-plugins-ugly |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | x264 |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | package | x265 |  | ✅ | ✅ |  | ✅ | ✅ |
| virtualization | package | gnome-boxes |  | ✅ |  |  |  |  |
| virtualization | package | virt-manager |  | ✅ |  |  |  |  |
| streaming | package | pipewire |  | ✅ |  |  | ✅ |  |
| streaming | package | wireplumber |  | ✅ |  |  | ✅ |  |
| streaming | package | xdg-desktop-portal |  | ✅ |  |  | ✅ |  |
| streaming | package | xdg-desktop-portal-gnome |  | ✅ |  |  | ✅ |  |
| reading | package | gjs |  | ✅ |  |  | ✅ |  |
| reading | package | webkitgtk-6.0 |  | ✅ |  |  | ✅ |  |
| reading | package | libadwaita |  | ✅ |  |  | ✅ |  |
| reading | package | gst-plugins-good |  | ✅ |  |  | ✅ |  |
| reading | package | hyphen-en |  | ✅ |  |  | ✅ |  |
| reading | package | meson |  | ✅ |  |  | ✅ |  |
| reading | package | ninja |  | ✅ |  |  | ✅ |  |
| reading | package | gettext |  | ✅ |  |  | ✅ |  |
| reading | package | pkgconf |  | ✅ |  |  | ✅ |  |
| reading | package | desktop-file-utils |  | ✅ |  |  | ✅ |  |
| android-file-transfer | package | android-file-transfer | ✅ |  |  |  |  |  |
| anki | package | anki | ✅ |  |  |  |  |  |
| ansible | package | ansible | ✅ |  |  |  |  |  |
| easyeffects | package | easyeffects | ✅ |  |  |  |  |  |
| easyeffects | package | lsp-plugins | ✅ |  |  |  |  |  |
| easyeffects | package | calf | ✅ |  |  |  |  |  |
| filezilla | package | filezilla | ✅ |  |  |  |  |  |
| freefilesync | package (AUR) | freefilesync-bin | ✅ |  |  |  |  |  |
| gnubg | package (AUR) | gnubg | ✅ |  |  |  |  |  |
| interview | package | jq |  |  |  | ✅ |  |  |
| interview | package | ripgrep |  |  |  | ✅ |  |  |
| interview | package | tree |  |  |  | ✅ |  |  |
| interview | package | httpie |  |  |  | ✅ |  |  |
| interview | package | fd |  |  |  | ✅ |  |  |
| interview | package | 7zip |  |  |  | ✅ |  |  |
| interview | package | unrar |  |  |  | ✅ |  |  |
| interview | package | docker-compose |  |  |  | ✅ |  |  |
| interview | package | ttf-jetbrains-mono-nerd |  |  |  | ✅ |  |  |
| interview | package | noto-fonts |  |  |  | ✅ |  |  |
| interview | package | noto-fonts-emoji |  |  |  | ✅ |  |  |
| interview | package | nss |  |  |  | ✅ |  |  |
| interview | package | dbeaver |  |  |  | ✅ |  |  |
| interview | package (AUR) | visual-studio-code-bin |  |  |  | ✅ |  |  |
| laptop | package | upower |  |  |  |  | ✅ |  |
| niri-session | package | niri |  |  |  | ✅ | ✅ | ✅ |
| niri-session | package | gammastep |  |  |  | ✅ | ✅ | ✅ |
| niri-session | package | hypridle |  |  |  | ✅ | ✅ | ✅ |
| niri-session | package | hyprlock |  |  |  | ✅ | ✅ | ✅ |
| niri-session | package | playerctl |  |  |  | ✅ | ✅ | ✅ |
| niri-session | package | pamixer |  |  |  | ✅ | ✅ | ✅ |
| niri-session | package | xdg-desktop-portal-gtk |  |  |  | ✅ | ✅ | ✅ |
| obs-studio | package | obs-studio | ✅ |  |  |  |  |  |
| steam | package | steam | ✅ |  |  |  |  |  |
| stress-ng | package | stress-ng | ✅ |  |  |  |  |  |
| valkey | package | valkey | ✅ |  |  |  |  |  |
| yt-dlp | package | yt-dlp | ✅ |  |  |  |  |  |
| core | recipe | `git-default-branch` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `git-user` — Configure git user and email |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `set-editor-to-code` — Set EDITOR to code (VS Code) |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `bluetooth` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `just` — just command runner - https://github.com/casey/just |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `podman-fuse-overlayfs` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `podman-registries` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `tailscale` — tunnel |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `ufw` — firewall: drop unsolicited inbound traffic (LAN + public IPv6), allow everything outbound. |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `zram-swap` — Compressed swap in RAM (zram), set up at every boot by systemd's zram-generator. The size |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `enable-server20-autocommit` — Enable the server-20 auto-commit units (timer every 5 min + commit at shutdown/logout) whe |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| core | recipe | `claude-code` — Claude Code, the native build: installs ~/.local/bin/claude, which keeps itself |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| node | recipe | `nvm-node-yarn` |  | ✅ | ✅ | ✅ | ✅ |  |
| dev | recipe | `email` — Email / Gmail backup deps: mbsync (isync) + OAuth2 (XOAUTH2) + notmuch. |  | ✅ | ✅ |  | ✅ |  |
| dev | recipe | `rust` — Install Rust using rustup |  | ✅ | ✅ |  | ✅ |  |
| dev | recipe | `trivy` |  | ✅ | ✅ |  | ✅ |  |
| desktop-base | recipe | `dolphin` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | recipe | `google-chrome` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | recipe | `noctalia` — Noctalia v5 - the native C++/Wayland rewrite. Built from the personal fork's `ioan` |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | recipe | `noctalia-scope-oom-policy` — Make the user manager pick up ~/.config/systemd/user/app-niri-noctalia-.scope.d/oom-policy |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop-base | recipe | `noctalia-watchdog-cron` — Keep ~/.local/bin/noctalia-watchdog.sh running. It respawns the noctalia shell 5 s after |  | ✅ | ✅ | ✅ | ✅ | ✅ |
| desktop | recipe | `mission-center` |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | recipe | `obsidian` |  | ✅ | ✅ |  | ✅ | ✅ |
| desktop | recipe | `rebuild-vlc-git` |  | ✅ | ✅ |  | ✅ | ✅ |
| hardware | recipe | `lm-sensors` |  | ✅ |  |  |  |  |
| hardware | recipe | `printer` |  | ✅ |  |  |  |  |
| streaming | recipe | `gnome-dark-theme` |  | ✅ |  |  | ✅ |  |
| host-repos | recipe | `alarm-cron` |  | ✅ |  |  |  |  |
| host-repos | recipe | `transcriber-worker-compose-cron` — Keep this machine running as the "tower" transcriber worker against production. |  | ✅ |  |  |  |  |
| home-server-client | recipe | `homeserver-share` — The home server's network share as an entry in Dolphin's Places: |  | ✅ |  |  | ✅ |  |
| reading | recipe | `ioans-foliate` — Ioan's Foliate - the e-book reader, built from the personal fork (github.com/ioandev/folia |  | ✅ |  |  | ✅ |  |
| android-studio | recipe | `android-studio` | ✅ |  |  |  |  |  |
| arduino-ide | recipe | `arduino-ide` | ✅ |  |  |  |  |  |
| audacity | recipe | `audacity` | ✅ |  |  |  |  |  |
| brave | recipe | `brave` | ✅ |  |  |  |  |  |
| cloudflared | recipe | `cloudflared` | ✅ |  |  |  |  |  |
| coolercontrol | recipe | `coolercontrol` | ✅ |  |  |  |  |  |
| dbeaver | recipe | `dbeaver` | ✅ |  |  |  |  |  |
| discord | recipe | `discord` | ✅ |  |  |  |  |  |
| dotnet-sdk | recipe | `dotnet-sdk` | ✅ |  |  |  |  |  |
| fsearch | recipe | `fsearch` | ✅ |  |  |  |  |  |
| interview | recipe | `dotnet-install-sdks` — Why not the distro packages (the dotnet-sdk recipe): the Manjaro repos stop at |  |  |  | ✅ |  |  |
| interview | recipe | `dotnet-interview-tools` — What a .NET task reaches for in its first minutes, made ready ahead of time: |  |  |  | ✅ |  |  |
| interview | recipe | `vscode-csharp` — VS Code extensions for C#: the language server and debugger, and a client for |  |  |  | ✅ |  |  |
| interview | recipe | `podman-socket` — Podman's Docker-compatible socket for the login user, and DOCKER_HOST pointing |  |  |  | ✅ |  |  |
| interview | recipe | `interview-container-images` — The database images that interview tasks ask for, pulled ahead of time so that |  |  |  | ✅ |  |  |
| java21 | recipe | `java21` | ✅ |  |  |  |  |  |
| laptop | recipe | `power-profiles-daemon` — Power profiles (power saver / balanced / performance) for a laptop. Noctalia's |  |  |  |  | ✅ |  |
| lefthook | recipe | `lefthook` — Load nvm so npm is available (node is managed by nvm on this system) | ✅ |  |  |  |  |  |
| ollama | recipe | `ollama` — local LLM runtime | ✅ |  |  |  |  |  |
| ollama | recipe | `ollama-compose-cron` — Disabled 2026-11-25: ollama compose stack no longer auto-started by cron. | ✅ |  |  |  |  |  |
| powershell | recipe | `powershell` | ✅ |  |  |  |  |  |
| rocm | recipe | `rocm` — ROCm HIP SDK + PyTorch with ROCm backend (AMD GPU compute). | ✅ |  |  |  |  |  |
| ventoy | recipe | `ventoy` | ✅ |  |  |  |  |  |
| vm-guest | recipe | `spice-guest-tools` |  |  | ✅ | ✅ |  |  |
| vm-guest | recipe | `mask-spice-vdagent-user-service` — Guest VMs must launch spice-vdagent exactly once. Two things try to: |  |  | ✅ | ✅ |  |  |
| vm-guest | recipe | `disable-hypridle-if-enabled` — Guest VMs shouldn't run hypridle (idle daemon → screen-off / lock / suspend). |  |  | ✅ | ✅ |  |  |
| virtualization | file | `~/.config/niri/scripts/vm-workspace-toggle.sh` |  | ✅ |  |  |  |  |
| virtualization | file | `~/.config/niri/scripts/vm-workspace.py` |  | ✅ |  |  |  |  |
| virtualization | file | `~/.local/bin/vm-console` |  | ✅ |  |  |  |  |
| android-file-transfer | file | `~/.local/bin/mount-s22` | ✅ |  |  |  |  |  |
| audacity | file | `~/.local/share/applications/audacity.desktop` | ✅ |  |  |  |  |  |
| interview | file | `~/Documents` |  |  |  | ✅ |  |  |
| interview | file | `~/Documents/install-rider.sh` |  |  |  | ✅ |  |  |
| server-tools | file | `~/.claude/skills/scan-server-secrets` |  |  |  |  |  | ✅ |
| ventoy | file | `~/.local/bin/ventoygui` | ✅ |  |  |  |  |  |
| vm-guest | file | `~/.local/bin/clipboard-bridge.sh` |  |  | ✅ | ✅ |  |  |
