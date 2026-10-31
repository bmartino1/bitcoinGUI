#!/bin/sh
set -eu
export HOME=/config
umask 077
mkdir -p /config/.bitcoin
# Keep the actual config file available for Qt's "Open Configuration File".
# Do not overwrite a user-supplied configuration.
if [ ! -e /config/.bitcoin/bitcoin.conf ]; then
    : > /config/.bitcoin/bitcoin.conf
fi
# jlesage baseimage already sets HOME and XDG paths inside /config.
# Launch with the baseimage's mapped non-root app user.
exec /opt/bitcoin/bin/bitcoin-qt -datadir=/config/.bitcoin
