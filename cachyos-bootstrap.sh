#!/usr/bin/env bash
set -euo pipefail

echo "=========================================================="
echo "   1. Graphics & Wine Gaming Bootstrap"
echo "=========================================================="

# Global WebKit fix
sudo mkdir -p /etc/environment.d
sudo tee /etc/environment.d/90-webkit-workaround.conf > /dev/null << 'INNER_EOF'
WEBKIT_DISABLE_DMABUF_RENDERER=1
WEBKIT_DMABUF_RENDERER_FORCE_SHM=1
INNER_EOF

# Intel Iris Xe drivers & kernel parameters
if lspci | grep -Ei 'vga|3d|display' | grep -qi 'intel'; then
    sudo pacman -S --needed --noconfirm intel-media-driver libva-utils vulkan-intel libvdpau-va-gl
    if pacman -Qq xf86-video-intel &>/dev/null; then
        sudo pacman -Rns --noconfirm xf86-video-intel
    fi

    sudo tee /etc/modprobe.d/i915.conf > /dev/null << 'INNER_EOF'
options i915 enable_guc=3 enable_fbc=1 enable_psr=0
INNER_EOF

    if command -v mkinitcpio &>/dev/null; then
        sudo mkinitcpio -P
    elif command -v dracut &>/dev/null; then
        sudo dracut --regenerate-all --force
    fi
fi

if command -v flatpak &>/dev/null; then
    sudo flatpak override --system --env=WEBKIT_DISABLE_DMABUF_RENDERER=1 || true
fi

# Core Wine & Gaming Runtimes
sudo pacman -S --needed --noconfirm \
    wine-staging winetricks protontricks zenity \
    vulkan-tools lib32-vulkan-driver cabextract p7zip flatpak

# Storage & Directory Layout
STORAGE_DIR="$HOME/Games/Storage"
PREFIX_DIR="$HOME/Games/Prefixes"
mkdir -p "$STORAGE_DIR" "$PREFIX_DIR/Classic-MMOs" "$PREFIX_DIR/Modern-Gaming"

# Provision Classic-MMOs Prefix
export WINEPREFIX="$PREFIX_DIR/Classic-MMOs"
export WINEARCH=win64
export WINEDEBUG="-all"
wineboot -u
ln -sfn "$STORAGE_DIR" "$WINEPREFIX/dosdevices/d:"
winetricks -q d3dx9 d3dcompiler_47 vcrun2022 corefonts

TMP_WV2="/tmp/MicrosoftEdgeWebview2Setup.exe"
curl -sL "https://go.microsoft.com/fwlink/p/?LinkId=2124703" -o "$TMP_WV2"
wine "$TMP_WV2" /silent /install || true
rm -f "$TMP_WV2"

# Provision Modern-Gaming Prefix
export WINEPREFIX="$PREFIX_DIR/Modern-Gaming"
export WINEARCH=win64
export WINEDEBUG="-all"
wineboot -u
ln -sfn "$STORAGE_DIR" "$WINEPREFIX/dosdevices/d:"
winetricks -q vcrun2022 corefonts
wine reg add "HKCU\\Software\\Wine\\Direct3D" /v "MaxVersionGL" /t REG_DWORD /d 0x40005 /f || true

echo "==> Bootstrap Complete!"
