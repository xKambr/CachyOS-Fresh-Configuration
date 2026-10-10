# CachyOS Gaming & Tablet Setup Scripts

A modular collection of post-installation setup and optimization scripts for Arch / CachyOS. This setup is specifically tuned for portable/convertible devices (such as Intel Iris Xe laptops and Windows tablets repurposed for Linux) with a focus on low-latency game streaming via Moonlight, pre-configured Wine gaming prefixes, and clean system maintenance.

---

## 📋 Features

- **Intel Iris Xe Tuning**: Configures `i915` kernel module options (`GuC/HuC`, `FBC`, disabling buggy `PSR`), installs modern VA-API/Vulkan stacks, and removes deprecated Intel Xorg drivers.
- **Pre-configured Wine Prefixes**:
  - `Classic-MMOs`: Optimized for older DirectX 9 titles (bundles DirectX 9, `d3dcompiler_47`, Visual C++ runtimes, and silent Microsoft Edge WebView2 runtime).
  - `Modern-Gaming`: Modern 64-bit runtime prefix mapped to unified local game storage.
  - Automatic `D:` drive symlink (`~/Games/Storage`) within both prefixes.
- **Convertible/Tablet Debloat**: Disables `iio-sensor-proxy` (auto-rotation overhead) and the Wayland virtual keyboard if you prefer using physical controls. Replaces Konsole with Alacritty.
- **Game Streaming & Performance**: Configures hardware acceleration flags (`iHD`, `va_gl`), low-latency Wayland tearing allowances, GameMode permissions, and opens local UFW firewall ports for Moonlight.
- **Convenient CLI Game Launcher**: Adds `rungame` to run executables directly inside selected Wine prefixes with GameMode.
- **System Maintenance Timers**: Enables automated NVMe TRIM (`fstrim.timer`), pacman cache management (`paccache.timer`), and Intel thermal throttling management (`thermald`).

---

## 📁 Repository Structure

| File | Purpose |
| :--- | :--- |
| `cachyos-bootstrap.sh` | Graphics drivers, WebKit workarounds, Wine runtimes, and Wine prefix provisioning. |
| `tablet-tune-and-debloat.sh` | Desktop environment tuning, input/sensor service masking, Alacritty migration, and streaming environment vars. |
| `system-finish-and-maintenance.sh` | Systemd background timers, UFW Moonlight rules, and installation of the `rungame` CLI helper. |

---

## 🚀 Recommended Execution Order

Run these scripts as a **normal user** (not root). They will prompt for `sudo` credentials when elevated permissions are required.

### 1. Clone the Repository
```bash
git clone https://github.com/<your-username>/<your-repo-name>.git
cd <your-repo-name>
chmod +x *.sh
```

### 2. Step 1: Graphics & Wine Bootstrap
Provisions graphics drivers, regenerates initramfs (`mkinitcpio`/`dracut`), and downloads initial prefix dependencies.
```bash
./cachyos-bootstrap.sh
```

### 3. Step 2: Tablet Tuning & Streaming Setup
Configures KDE Wayland settings, installs Moonlight and GameMode, and masks sensor services.
```bash
./tablet-tune-and-debloat.sh
```

### 4. Step 3: Final Maintenance & Game Launcher
Enables storage timers, sets up firewall rules, and creates the `rungame` launcher in `~/.local/bin/rungame`.
```bash
./system-finish-and-maintenance.sh
```

> **Note:** Log out or reboot after running the scripts to ensure group changes (`gamemode`), kernel driver parameters, and environment files take full effect.

---

## 🎮 Using the `rungame` Launcher

The setup provides a helper script linked to your `PATH` that invokes Feral Interactive's `gamemode` and routes execution into the corresponding Wine environment:

```bash
# Launch inside the Classic-MMOs prefix:
rungame classic "D:\Path\To\Game.exe"
# Or using shorthand:
rungame c "/home/user/Games/Storage/ClassicGame/game.exe"

# Launch inside the Modern-Gaming prefix:
rungame modern "C:\Program Files\Battle.net\Battle.net.exe"
# Or using shorthand:
rungame m "D:\Games\ModernLauncher\launcher.exe"
```

### Prefix Directory Layout

```text
~/Games/
├── Storage/                   <-- Mapped to D: in both prefixes
└── Prefixes/
    ├── Classic-MMOs/          <-- DX9 / WebView2 / vcrun2022
    └── Modern-Gaming/         <-- 64-bit Direct3D / modern runtimes
```

---

## ⚙️ Hardware & Desktop Assumptions

- **Distribution**: CachyOS / Arch Linux
- **GPU**: Intel Integrated Graphics (Iris Xe / Gen12+)
- **Desktop Environment**: KDE Plasma (Wayland)
- **Init System**: systemd

---

## 🛡️ License

Distributed under the [MIT License](LICENSE). Feel free to adapt and customize for your own setup.