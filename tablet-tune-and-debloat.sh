#!/usr/bin/env bash
set -euo pipefail

echo "=========================================================="
echo "   2. Tablet Debloat & Streaming Optimization"
echo "=========================================================="

# Install preferred tools & gaming daemons
sudo pacman -S --needed --noconfirm \
    alacritty moonlight-qt gamemode lib32-gamemode mangohud lib32-mangohud

# Set Alacritty default & remove Konsole
kwriteconfig6 --file kdeglobals --group General --key TerminalApplication "alacritty" || true
kwriteconfig6 --file kdeglobals --group General --key TerminalService "alacritty.desktop" || true
sudo mkdir -p /etc/xdg
echo "alacritty.desktop" | sudo tee /etc/xdg/terminal-exec.conf > /dev/null

if pacman -Qq konsole &>/dev/null; then
    sudo pacman -Rns --noconfirm konsole || sudo pacman -Rdd --noconfirm konsole
fi

# Disable touch/tablet sensor daemons & virtual keyboard
if systemctl is-active --quiet iio-sensor-proxy || systemctl is-enabled --quiet iio-sensor-proxy; then
    sudo systemctl stop iio-sensor-proxy || true
    sudo systemctl disable --now iio-sensor-proxy || true
    sudo systemctl mask iio-sensor-proxy || true
fi
kwriteconfig6 --file kwinrc --group Wayland --key VirtualKeyboardEnabled false || true

# Low-latency streaming environment & Gamemode permissions
mkdir -p "$HOME/.config/environment.d"
cat << 'INNER_EOF' > "$HOME/.config/environment.d/moonlight-gaming.conf"
LIBVA_DRIVER_NAME=iHD
VDPAU_DRIVER=va_gl
KWIN_DRM_ALLOW_NATIVE_TEARING=1
INNER_EOF

sudo usermod -aG gamemode "$USER" || true

echo "==> Debloat & Tuning Complete!"
