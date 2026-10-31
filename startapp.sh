#!/bin/sh
set -eu
export HOME=/config
umask 077
/usr/local/bin/seed-bitcoin-conf.sh
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-/config/xdg/config}"
mkdir -p "$XDG_CONFIG_HOME"
if command -v xdg-mime >/dev/null 2>&1; then
  xdg-mime default bitcoin-config-editor.desktop text/plain || true
fi
exec /opt/bitcoin/bin/bitcoin-qt -datadir=/config/.bitcoin
