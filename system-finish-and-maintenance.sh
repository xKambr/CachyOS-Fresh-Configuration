#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -eq 0 ]; then
    echo "[-] Error: Run this as your normal user, not sudo."
    exit 1
fi

echo "=========================================================="
echo "   Post-Install Maintenance & System Finalization"
echo "=========================================================="

# 1. Enable Storage Maintenance Timers
echo "[+] Enabling NVMe TRIM and Pacman cache pruning timers..."
sudo systemctl enable --now fstrim.timer

# Pacman cache cleaning utility
sudo pacman -S --needed --noconfirm pacman-contrib
sudo systemctl enable --now paccache.timer

# 2. Intel Thermal Management (Smooth Iris Xe Thermal Throttling)
echo "[+] Configuring Intel thermal management..."
sudo pacman -S --needed --noconfirm thermald
sudo systemctl enable --now thermald

# 3. Configure UFW for Moonlight LAN Streaming
echo "[+] Opening Moonlight streaming ports on UFW..."
if command -v ufw &>/dev/null; then
    sudo ufw allow 47984,47989,48010/tcp comment 'Moonlight TCP' || true
    sudo ufw allow 47998,47999,48000,48002,48010/udp comment 'Moonlight UDP' || true
    sudo ufw reload || true
fi

# 4. Create Game Launch Helper Script
echo "[+] Creating quick game launcher helper (~/.local/bin/rungame)..."
mkdir -p "$HOME/.local/bin"

cat << 'EOF' > "$HOME/.local/bin/rungame"
#!/usr/bin/env bash
# Quick helper to launch games with Gamemode and isolated prefixes
# Usage: rungame classic "D:\Path\To\Game.exe"
#        rungame modern "C:\Program Files\Battle.net\Battle.net.exe"

PREFIX_TYPE="${1:-}"
EXE_PATH="${2:-}"

if [[ -z "$PREFIX_TYPE" || -z "$EXE_PATH" ]]; then
    echo "Usage: rungame [classic|modern] <path-to-exe>"
    exit 1
fi

case "$PREFIX_TYPE" in
    classic|c)
        export WINEPREFIX="$HOME/Games/Prefixes/Classic-MMOs"
        ;;
    modern|m)
        export WINEPREFIX="$HOME/Games/Prefixes/Modern-Gaming"
        ;;
    *)
        echo "[-] Unknown prefix type. Use 'classic' or 'modern'."
        exit 1
        ;;
esac

export WINEDEBUG="-all"
gamemode run env WINEPREFIX="$WINEPREFIX" wine "$EXE_PATH"
EOF

chmod +x "$HOME/.local/bin/rungame"

# Ensure ~/.local/bin is in PATH for future sessions
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.zshrc"
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
fi

echo "=========================================================="
echo " Maintenance setup complete! Base system is fully prepped."
echo "=========================================================="
