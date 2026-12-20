# Machine checklist

Generated 2026-12-20 from `.chezmoidata/machine.yaml`. ✅ = chezmoi installs / runs it on that profile; empty = not on that profile. Package names for: **arch**.

Rows are in the order machine-setup works: first the recipes that run before packages, then packages, then recipes, then group-only files.

| Group | Type | Item | full | guest |
|---|---|---|:---:|:---:|
| core | recipe (before packages) | `system-update` | ✅ | ✅ |
| core | recipe (before packages) | `podman` | ✅ | ✅ |
| core | package | htop | ✅ | ✅ |
| core | package | zip | ✅ | ✅ |
| core | package | unzip | ✅ | ✅ |
| core | package | yq | ✅ | ✅ |
| core | package | zellij | ✅ | ✅ |
| core | package | yt-dlp | ✅ | ✅ |
| core | package | github-cli | ✅ | ✅ |
| core | package | python | ✅ | ✅ |
| core | package | python-pip | ✅ | ✅ |
| core | package | podman-docker | ✅ | ✅ |
| dev | package | ansible | ✅ | ✅ |
| dev | package | clang | ✅ | ✅ |
| dev | package | maven | ✅ | ✅ |
| dev | package | stress-ng | ✅ | ✅ |
| dev | package | go | ✅ | ✅ |
| dev | package | apache | ✅ | ✅ |
| dev | package | valkey | ✅ | ✅ |
| dev | package | openssl | ✅ | ✅ |
| dev | package | pkgconf | ✅ | ✅ |
| dev | package | libsoup3 | ✅ | ✅ |
| dev | package | webkit2gtk-4.1 | ✅ | ✅ |
| dev | package | gitleaks | ✅ | ✅ |
| dev | package | libva-utils | ✅ | ✅ |
| dev | package (AUR) | python312 | ✅ | ✅ |
| dev | package (AUR) | gnubg | ✅ | ✅ |
| dev | package (AUR) | visual-studio-code-bin | ✅ | ✅ |
| desktop | package | anki | ✅ | ✅ |
| desktop | package | filelight | ✅ | ✅ |
| desktop | package | filezilla | ✅ | ✅ |
| desktop | package | gimp | ✅ | ✅ |
| desktop | package | gnome-clocks | ✅ | ✅ |
| desktop | package | gparted | ✅ | ✅ |
| desktop | package | gpu-screen-recorder | ✅ | ✅ |
| desktop | package | xournalpp | ✅ | ✅ |
| desktop | package | grim | ✅ | ✅ |
| desktop | package | slurp | ✅ | ✅ |
| desktop | package | swappy | ✅ | ✅ |
| desktop | package | wl-clipboard | ✅ | ✅ |
| desktop | package | gnome-keyring | ✅ | ✅ |
| desktop | package | libsecret | ✅ | ✅ |
| desktop | package | polkit-gnome | ✅ | ✅ |
| desktop | package | vlc | ✅ | ✅ |
| desktop | package | ffmpeg | ✅ | ✅ |
| desktop | package | gst-libav | ✅ | ✅ |
| desktop | package | gst-plugins-base | ✅ | ✅ |
| desktop | package | gst-plugins-good | ✅ | ✅ |
| desktop | package | gst-plugins-bad | ✅ | ✅ |
| desktop | package | gst-plugins-ugly | ✅ | ✅ |
| desktop | package | x264 | ✅ | ✅ |
| desktop | package | x265 | ✅ | ✅ |
| desktop | package (AUR) | xwayland-satellite | ✅ | ✅ |
| virtualization | package | gnome-boxes | ✅ |  |
| virtualization | package | virt-manager | ✅ |  |
| usb-devices | package | android-file-transfer | ✅ |  |
| usb-devices | package (AUR) | freefilesync-bin | ✅ |  |
| audio | package | easyeffects | ✅ |  |
| audio | package | lsp-plugins | ✅ |  |
| audio | package | calf | ✅ |  |
| streaming | package | obs-studio | ✅ |  |
| streaming | package | pipewire | ✅ |  |
| streaming | package | wireplumber | ✅ |  |
| streaming | package | xdg-desktop-portal | ✅ |  |
| streaming | package | xdg-desktop-portal-gnome | ✅ |  |
| gaming | package | steam | ✅ |  |
| core | recipe | `git-default-branch` | ✅ | ✅ |
| core | recipe | `git-user` — Configure git user and email | ✅ | ✅ |
| core | recipe | `set-editor-to-code` — Set EDITOR to code (VS Code) | ✅ | ✅ |
| core | recipe | `bluetooth` | ✅ | ✅ |
| core | recipe | `just` — just command runner - https://github.com/casey/just | ✅ | ✅ |
| core | recipe | `podman-fuse-overlayfs` | ✅ | ✅ |
| core | recipe | `podman-registries` | ✅ | ✅ |
| core | recipe | `tailscale` — tunnel | ✅ | ✅ |
| core | recipe | `ufw` — firewall: drop unsolicited inbound traffic (LAN + public IPv6), allow everything outbound. | ✅ | ✅ |
| core | recipe | `enable-server20-autocommit` — Enable the server-20 auto-commit units (timer every 5 min + commit at shutdown/logout) whe | ✅ | ✅ |
| dev | recipe | `cloudflared` | ✅ | ✅ |
| dev | recipe | `dbeaver` | ✅ | ✅ |
| dev | recipe | `dotnet-sdk` | ✅ | ✅ |
| dev | recipe | `email` — Email / Gmail backup deps: mbsync (isync) + OAuth2 (XOAUTH2) + notmuch. | ✅ | ✅ |
| dev | recipe | `java21` | ✅ | ✅ |
| dev | recipe | `nvm-node-yarn` | ✅ | ✅ |
| dev | recipe | `lefthook` — Load nvm so npm is available (node is managed by nvm on this system) | ✅ | ✅ |
| dev | recipe | `powershell` | ✅ | ✅ |
| dev | recipe | `rust` — Install Rust using rustup | ✅ | ✅ |
| dev | recipe | `trivy` | ✅ | ✅ |
| desktop | recipe | `brave` | ✅ | ✅ |
| desktop | recipe | `dolphin` | ✅ | ✅ |
| desktop | recipe | `fsearch` | ✅ | ✅ |
| desktop | recipe | `google-chrome` | ✅ | ✅ |
| desktop | recipe | `mission-center` | ✅ | ✅ |
| desktop | recipe | `noctalia` — Noctalia v5 - the native C++/Wayland rewrite. Built from the personal fork's `ioan` | ✅ | ✅ |
| desktop | recipe | `noctalia-scope-oom-policy` — Make the user manager pick up ~/.config/systemd/user/app-niri-noctalia-.scope.d/oom-policy | ✅ | ✅ |
| desktop | recipe | `noctalia-watchdog-cron` — Keep ~/.local/bin/noctalia-watchdog.sh running. It respawns the noctalia shell 5 s after | ✅ | ✅ |
| desktop | recipe | `obsidian` | ✅ | ✅ |
| desktop | recipe | `rebuild-vlc-git` | ✅ | ✅ |
| hardware | recipe | `coolercontrol` | ✅ |  |
| hardware | recipe | `lm-sensors` | ✅ |  |
| hardware | recipe | `printer` | ✅ |  |
| hardware | recipe | `zram-swap` — Swapping to compressed RAM is far faster than swapping to disk and needs no partition or s | ✅ |  |
| usb-devices | recipe | `arduino-ide` | ✅ |  |
| usb-devices | recipe | `ventoy` | ✅ |  |
| audio | recipe | `audacity` | ✅ |  |
| streaming | recipe | `discord` | ✅ |  |
| streaming | recipe | `gnome-dark-theme` | ✅ |  |
| android-dev | recipe | `android-studio` | ✅ |  |
| local-ai | recipe | `ollama` — local LLM runtime | ✅ |  |
| local-ai | recipe | `ollama-compose-cron` — Disabled 2026-11-25: ollama compose stack no longer auto-started by cron. | ✅ |  |
| local-ai | recipe | `rocm` — ROCm HIP SDK + PyTorch with ROCm backend (AMD GPU compute). | ✅ |  |
| host-repos | recipe | `alarm-cron` | ✅ |  |
| host-repos | recipe | `transcriber-worker-compose-cron` — Keep this machine running as the "tower" transcriber worker against production. | ✅ |  |
| vm-guest | recipe | `spice-guest-tools` |  | ✅ |
| vm-guest | recipe | `mask-spice-vdagent-user-service` — Guest VMs must launch spice-vdagent exactly once. Two things try to: |  | ✅ |
| vm-guest | recipe | `disable-hypridle-if-enabled` — Guest VMs shouldn't run hypridle (idle daemon → screen-off / lock / suspend). |  | ✅ |
| virtualization | file | `~/.config/niri/scripts/vm-workspace-toggle.sh` | ✅ |  |
| usb-devices | file | `~/.local/bin/ventoygui` | ✅ |  |
| usb-devices | file | `~/.local/bin/mount-s22` | ✅ |  |
| audio | file | `~/.local/share/applications/audacity.desktop` | ✅ |  |
| vm-guest | file | `~/.local/bin/clipboard-bridge.sh` |  | ✅ |
