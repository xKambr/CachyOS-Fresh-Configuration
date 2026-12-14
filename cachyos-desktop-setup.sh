#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# CachyOS Desktop Post-Install Setup
# Target Hardware: AMD Ryzen 5 3600 + Intel Arc B580 (Battlemage)
# Desktop: KDE Plasma 6 (Wayland)
# ==============================================================================

if [[ "$EUID" -eq 0 ]]; then
    echo "[-] Error: Run this script as your normal user, not with sudo/root."
    exit 1
fi

TARGET_USER="${USER:-$(id -un)}"

info() { echo -e "\n\033[1;34m[+]\033[0m $*"; }
warn() { echo -e "\033[1;33m[!]\033[0m $*"; }

if ! grep -q '^\[cachyos\]' /etc/pacman.conf 2>/dev/null; then
    warn "CachyOS repository ([cachyos]) was not detected in /etc/pacman.conf."
    warn "Packages such as cachyos-gaming-meta, proton-cachyos-slr, protonplus, and sunshine require CachyOS repositories."
fi

# Keep sudo alive for the duration of the script and clean up child sleep on exit
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
trap 'pkill -P "$SUDO_KEEPALIVE_PID" 2>/dev/null || true; kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

echo "=========================================================="
echo "   CachyOS Desktop Setup (Ryzen 3600 + Intel Arc B580)"
echo "=========================================================="

# ------------------------------------------------------------------------------
# 1. Core Packages: Intel Arc B580, CachyOS Gaming, Terminal & Streaming
# ------------------------------------------------------------------------------
info "Updating system and installing graphics, gaming, terminal, and streaming packages..."

PACKAGES=(
    # Intel Arc B580 (Vulkan, VA-API, oneVPL/QSV, Firmware) + Ryzen 5 3600 microcode
    mesa lib32-mesa
    vulkan-intel lib32-vulkan-intel
    intel-media-driver vpl-gpu-rt gst-plugin-va
    libva-utils vulkan-tools
    linux-firmware-intel amd-ucode

    # CachyOS Gaming & Proton Stack (pairs with native ananicy-cpp + game-performance)
    cachyos-gaming-meta
    cachyos-gaming-applications
    proton-cachyos-slr
    protonplus
    flatpak

    # Terminal (keep Konsole, add Alacritty + XDG terminal launcher)
    alacritty
    xdg-terminal-exec

    # Streaming Host
    sunshine

    # Maintenance
    pacman-contrib
)

sudo pacman -Syu --needed --noconfirm "${PACKAGES[@]}"

# ------------------------------------------------------------------------------
# 2. Hardware Diagnostics, Intel Arc Environment & WebKit Workaround
# ------------------------------------------------------------------------------
info "Checking Intel Arc B580 driver/ReBAR state & configuring environment..."

if command -v lspci &>/dev/null; then
    INTEL_PCI="$(lspci -Dn 2>/dev/null | awk '$2 ~ /^(0300|0302|0380):$/ && $3 ~ /^8086:/ {print $1; exit}' || true)"
    if [[ -n "$INTEL_PCI" ]]; then
        PCI_DETAILS="$(sudo lspci -v -s "$INTEL_PCI" 2>/dev/null || true)"
        if [[ -n "$PCI_DETAILS" ]]; then
            KDRV="$(printf '%s\n' "$PCI_DETAILS" | awk -F': ' '/Kernel driver in use:/ {print $2; exit}' || true)"
            if [[ "$KDRV" != "xe" ]]; then
                warn "Intel GPU ($INTEL_PCI) is using kernel driver '${KDRV:-unknown}' instead of 'xe'. Battlemage (Arc B580) requires Linux >= 6.12 with the xe driver."
            fi
            if ! printf '%s\n' "$PCI_DETAILS" | grep -Eq 'Memory at .*\[size=[0-9]+G\]'; then
                warn "Resizable BAR (ReBAR) does not appear active on Intel GPU ($INTEL_PCI). Verify 'Above 4G Decoding' and 'Resizable BAR' are enabled in your AM4 BIOS."
            fi
        fi
    else
        warn "No Intel GPU detected via lspci; skipping Intel driver and ReBAR diagnostics."
    fi
fi

mkdir -p "$HOME/.config/environment.d"
cat << 'EOF' > "$HOME/.config/environment.d/intel-arc.conf"
LIBVA_DRIVER_NAME=iHD
EOF

sudo mkdir -p /etc/environment.d
sudo tee /etc/environment.d/90-webkit-workaround.conf > /dev/null << 'EOF'
WEBKIT_DMABUF_RENDERER_FORCE_SHM=1
# Legacy fallback if an older app still renders blank windows:
# WEBKIT_DISABLE_DMABUF_RENDERER=1
EOF

if command -v flatpak &>/dev/null; then
    sudo flatpak remote-add --if-not-exists --system flathub https://dl.flathub.org/repo/flathub.flatpakrepo \
        || warn "Could not add Flathub system remote."
    sudo flatpak override --system --env=WEBKIT_DMABUF_RENDERER_FORCE_SHM=1 \
        || warn "Could not apply Flatpak WebKit SHM override."
fi

# ------------------------------------------------------------------------------
# 3. Terminal Setup: Alacritty Default + Tokyo Night Palette (Alacritty & Konsole)
# ------------------------------------------------------------------------------
info "Setting Alacritty as default terminal & applying Tokyo Night theme..."

if command -v kwriteconfig6 &>/dev/null; then
    kwriteconfig6 --file kdeglobals --group General --key TerminalApplication "alacritty" \
        || warn "Could not set TerminalApplication in kdeglobals."
    kwriteconfig6 --file kdeglobals --group General --key TerminalService "Alacritty.desktop" \
        || warn "Could not set TerminalService in kdeglobals."
else
    warn "kwriteconfig6 not found; skipping kdeglobals terminal configuration."
fi

mkdir -p "$HOME/.config"
printf '%s\n' "Alacritty.desktop" > "$HOME/.config/xdg-terminals.list"
sudo mkdir -p /etc/xdg
printf '%s\n' "Alacritty.desktop" | sudo tee /etc/xdg/xdg-terminals.list > /dev/null

cat << 'EOF' > "$HOME/.config/environment.d/10-terminal.conf"
TERMINAL=alacritty
EOF

# Alacritty Tokyo Night theme (kept modular so existing alacritty.toml is preserved)
mkdir -p "$HOME/.config/alacritty"
cat << 'EOF' > "$HOME/.config/alacritty/tokyo-night.toml"
[colors.primary]
background = "#1a1b26"
foreground = "#c0caf5"

[colors.cursor]
text = "#1a1b26"
cursor = "#c0caf5"

[colors.selection]
text = "#c0caf5"
background = "#283457"

[colors.normal]
black   = "#15161e"
red     = "#f7768e"
green   = "#9ece6a"
yellow  = "#e0af68"
blue    = "#7aa2f7"
magenta = "#bb9af7"
cyan    = "#7dcfff"
white   = "#a9b1d6"

[colors.bright]
black   = "#414868"
red     = "#ff899d"
green   = "#9fe044"
yellow  = "#faba4a"
blue    = "#8db0ff"
magenta = "#c7a9ff"
cyan    = "#a4daff"
white   = "#c0caf5"
EOF

ALACRITTY_CONF="$HOME/.config/alacritty/alacritty.toml"
if [[ ! -e "$ALACRITTY_CONF" ]]; then
    cat << 'EOF' > "$ALACRITTY_CONF"
[general]
import = ["~/.config/alacritty/tokyo-night.toml"]
EOF
elif ! grep -q "tokyo-night.toml" "$ALACRITTY_CONF"; then
    warn "$ALACRITTY_CONF already exists and was left untouched. Add '\"~/.config/alacritty/tokyo-night.toml\"' under [general] import = [...] to enable the theme."
fi

# Konsole Tokyo Night colorscheme + active profile
mkdir -p "$HOME/.local/share/konsole"
cat << 'EOF' > "$HOME/.local/share/konsole/TokyoNight.colorscheme"
[Background]
Color=26,27,38

[BackgroundIntense]
Color=40,52,87

[Color0]
Color=21,22,30

[Color0Intense]
Color=65,72,104

[Color1]
Color=247,118,142

[Color1Intense]
Color=255,137,157

[Color2]
Color=158,206,106

[Color2Intense]
Color=159,224,68

[Color3]
Color=224,175,104

[Color3Intense]
Color=250,186,74

[Color4]
Color=122,162,247

[Color4Intense]
Color=141,176,255

[Color5]
Color=187,154,247

[Color5Intense]
Color=199,169,255

[Color6]
Color=125,207,255

[Color6Intense]
Color=164,218,255

[Color7]
Color=169,177,214

[Color7Intense]
Color=192,202,245

[Foreground]
Color=192,202,245

[ForegroundIntense]
Bold=true
Color=192,202,245

[General]
Description=Tokyo Night
Opacity=1
EOF

cat << 'EOF' > "$HOME/.local/share/konsole/TokyoNight.profile"
[Appearance]
ColorScheme=TokyoNight

[General]
Name=TokyoNight
Parent=FALLBACK/
EOF

if command -v kwriteconfig6 &>/dev/null; then
    kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile "TokyoNight.profile" \
        || warn "Could not set DefaultProfile in konsolerc."
fi

# ------------------------------------------------------------------------------
# 4. Sunshine Streaming Host & UFW Firewall Rules
# ------------------------------------------------------------------------------
info "Configuring Sunshine streaming host and UFW firewall..."

sudo mkdir -p /etc/modules-load.d
printf '%s\n' "uinput" | sudo tee /etc/modules-load.d/uinput.conf > /dev/null
sudo modprobe uinput || warn "Could not load uinput kernel module right now (it will load on reboot)."

sudo usermod -aG input "$TARGET_USER" || warn "Could not add $TARGET_USER to the input group."

if command -v sunshine &>/dev/null; then
    SUNSHINE_BIN="$(readlink -f "$(command -v sunshine)")"
    sudo setcap cap_sys_admin+p "$SUNSHINE_BIN" \
        || warn "Could not set cap_sys_admin+p on $SUNSHINE_BIN; Wayland portal capture will be used instead of KMS."
else
    warn "sunshine binary not found on PATH; skipping capability setup."
fi

SUNSHINE_UNIT=""
if USER_UNITS="$(systemctl --user list-unit-files --no-legend --no-pager 2>/dev/null || true)"; then
    if printf '%s\n' "$USER_UNITS" | awk '{print $1}' | grep -qx 'app-dev.lizardbyte.app.Sunshine.service'; then
        SUNSHINE_UNIT="app-dev.lizardbyte.app.Sunshine.service"
    elif printf '%s\n' "$USER_UNITS" | awk '{print $1}' | grep -qx 'sunshine.service'; then
        SUNSHINE_UNIT="sunshine.service"
    fi
fi

if [[ -n "$SUNSHINE_UNIT" ]]; then
    systemctl --user daemon-reload || true
    systemctl --user import-environment LIBVA_DRIVER_NAME 2>/dev/null || true
    systemctl --user enable "$SUNSHINE_UNIT" \
        || warn "Could not enable $SUNSHINE_UNIT."
    if [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]]; then
        systemctl --user restart "$SUNSHINE_UNIT" \
            || warn "Could not start $SUNSHINE_UNIT right now; it will start on next graphical login."
    else
        warn "No active graphical session detected; $SUNSHINE_UNIT is enabled and will start on next KDE login."
    fi
else
    warn "Could not query systemd user units or locate Sunshine unit. Once logged into KDE Plasma, run: systemctl --user enable --now app-dev.lizardbyte.app.Sunshine.service"
fi

if command -v ufw &>/dev/null; then
    sudo ufw allow 47984,47989,48010/tcp comment 'Sunshine/Moonlight TCP' \
        || warn "Failed to add UFW TCP rules for Sunshine."
    sudo ufw allow 47998,47999,48000,48002,48010/udp comment 'Sunshine/Moonlight UDP' \
        || warn "Failed to add UFW UDP rules for Sunshine."
    sudo ufw allow 5353/udp comment 'mDNS for Moonlight LAN discovery' \
        || warn "Failed to add UFW mDNS rule (5353/udp)."

    # Port 47990/tcp (Sunshine Web UI) is intentionally kept closed so admin UI stays local on https://localhost:47990
    if sudo ufw status 2>/dev/null | grep -q "Status: active"; then
        sudo ufw reload || warn "Failed to reload UFW."
    else
        warn "UFW is installed but inactive; Sunshine rules were added, but the firewall was not enabled automatically."
    fi
else
    warn "UFW not installed; skipping firewall rules."
fi

# ------------------------------------------------------------------------------
# 5. System Maintenance Timers
# ------------------------------------------------------------------------------
info "Enabling NVMe TRIM and Pacman cache cleanup timers..."

sudo systemctl enable --now fstrim.timer paccache.timer

echo ""
echo "=========================================================="
echo "   Setup Complete!"
echo "=========================================================="
echo "Next steps:"
echo "  1. Reboot or log out/in for 'input' group membership and environment.d changes to take effect."
echo "  2. Open https://localhost:47990 in your browser to set Sunshine credentials and pair Moonlight."
echo "  3. In Steam / Lutris / Heroic, use CachyOS's built-in 'game-performance %command%' wrapper"
echo "     (pairs cleanly with CachyOS's default ananicy-cpp service)."
echo "  4. Launch ProtonPlus to install or update GE-Proton builds whenever needed."
