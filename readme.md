# CachyOS Desktop Setup (`experimental`)

A single, idempotent post-installation setup script ([`cachyos-desktop-setup.sh`](cachyos-desktop-setup.sh)) for **CachyOS (KDE Plasma 6 Wayland)** on a desktop running an **AMD Ryzen 5 3600** and **Intel Arc B580 (Battlemage)**.

> **Note:** This script is built specifically for **CachyOS** (it relies on the `[cachyos]` repositories for `cachyos-gaming-meta`, `cachyos-gaming-applications`, `proton-cachyos-slr`, `protonplus`, and `sunshine`) rather than vanilla Arch Linux.

---

## 📋 What It Configures

- **Intel Arc B580 & Ryzen 5 3600 Stack**:
  - Updates the system (`pacman -Syu`) and installs `mesa`, `lib32-mesa`, `vulkan-intel`, `lib32-vulkan-intel`, `intel-media-driver`, `vpl-gpu-rt` (oneVPL / QuickSync hardware encoding), `gst-plugin-va`, `libva-utils`, `vulkan-tools`, `linux-firmware-intel`, and `amd-ucode`.
  - Sets `LIBVA_DRIVER_NAME=iHD` in `~/.config/environment.d/intel-arc.conf`.
  - Runs non-blocking hardware checks to verify the `xe` kernel driver and **Resizable BAR (ReBAR)** / **Above 4G Decoding** status on your AM4 board.
- **CachyOS Gaming & Proton Stack**:
  - Installs `cachyos-gaming-meta`, `cachyos-gaming-applications` (Steam, Lutris, Heroic, MangoHud, Gamescope, GOverlay), `proton-cachyos-slr`, `protonplus` (for installing/managing **GE-Proton** and custom Proton builds), and `flatpak` (with the **Flathub** remote configured).
  - Relies on CachyOS's built-in `ananicy-cpp` daemon and `game-performance` wrapper instead of `gamemode` to avoid priority conflicts.
- **Terminal & Tokyo Night Palette**:
  - Installs `alacritty` and `xdg-terminal-exec` while keeping `konsole`.
  - Configures `Alacritty.desktop` as the default terminal in KDE (`kdeglobals`), XDG (`~/.config/xdg-terminals.list` and `/etc/xdg/xdg-terminals.list`), and `TERMINAL=alacritty` (`~/.config/environment.d/10-terminal.conf`) so Dolphin, `cachy-update`, and desktop apps launch Alacritty.
  - Writes a matching **Tokyo Night** theme non-destructively for Alacritty (`~/.config/alacritty/tokyo-night.toml`, imported automatically if `alacritty.toml` does not already exist) and activates `TokyoNight.colorscheme` via `TokyoNight.profile` in `konsolerc`.
- **Sunshine Streaming Host & UFW Firewall**:
  - Installs `sunshine`, enables the `uinput` kernel module (`/etc/modules-load.d/uinput.conf`), adds your user to the `input` group, grants `cap_sys_admin+p` for low-latency KMS Wayland capture, imports `LIBVA_DRIVER_NAME`, and enables `app-dev.lizardbyte.app.Sunshine.service`.
  - If `ufw` is installed, opens Moonlight/Sunshine streaming ports (`47984,47989,48010/tcp`, `47998,47999,48000,48002,48010/udp`) plus mDNS (`5353/udp`) for LAN discovery, while keeping `47990/tcp` closed so the Sunshine Web UI stays local (`https://localhost:47990`). Reloads UFW only if it is already active.
- **Maintenance & Compatibility**:
  - Installs `pacman-contrib` and enables `fstrim.timer` and `paccache.timer`.
  - Sets `WEBKIT_DMABUF_RENDERER_FORCE_SHM=1` in `/etc/environment.d/90-webkit-workaround.conf` and system Flatpak overrides (with `WEBKIT_DISABLE_DMABUF_RENDERER=1` documented as a legacy fallback).

---

## 🚀 Usage

Run as your **normal user** (not `root` or `sudo` — the script prompts for `sudo` once and keeps it alive until exit):

```bash
chmod +x cachyos-desktop-setup.sh
./cachyos-desktop-setup.sh
```

---

## ✅ Post-Install Checklist

1. **Reboot or log out/in** so `input` group membership and `environment.d` variables take full effect.
2. **Verify BIOS settings** (if the script warns about ReBAR): ensure **Above 4G Decoding** and **Resizable BAR** are enabled for the Intel Arc B580.
3. **Configure Sunshine**: open `https://localhost:47990` locally to set credentials and pair your Moonlight client.
4. **Launch games with `game-performance %command%`** in Steam, Lutris, or Heroic to pair performance power profiles with `ananicy-cpp`.
5. **Install GE-Proton** on demand via **ProtonPlus** whenever a title needs it outside Valve Proton / `proton-cachyos-slr`.

---

## 🛡️ License

Distributed under the [MIT License](LICENSE).