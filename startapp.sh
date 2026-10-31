#!/bin/sh
set -eu
export HOME=/config
mkdir -p /config/.bitcoin
# Baseimage runs application as its mapped app user; no sudo, chmod 777 or self-updater.
/opt/bitcoin/bin/bitcoin-qt -datadir=/config/.bitcoin
