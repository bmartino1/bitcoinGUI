#!/bin/sh
set -eu
export HOME=/config
umask 077
mkdir -p /config/.bitcoin
if [ ! -e /config/.bitcoin/bitcoin.conf ]; then
    : > /config/.bitcoin/bitcoin.conf
fi

# jlesage stores XDG configuration on the persistent /config mount.
# Global /etc/xdg/mimeapps.list alone can be overridden by this user profile.
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-/config/xdg/config}"
mkdir -p "$XDG_CONFIG_HOME"
if command -v xdg-mime >/dev/null 2>&1; then
    xdg-mime default bitcoin-config-editor.desktop text/plain || true
    echo "[bitcoinGUI] text/plain editor: $(xdg-mime query default text/plain 2>/dev/null || true)"
fi
echo "[bitcoinGUI] config file: /config/.bitcoin/bitcoin.conf"

exec /opt/bitcoin/bin/bitcoin-qt -datadir=/config/.bitcoin
