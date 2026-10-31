#!/bin/sh
# First-run bitcoin.conf seeding. Never overwrite a nonempty file.
set -eu
conf=/config/.bitcoin/bitcoin.conf
mkdir -p /config/.bitcoin
if [ -s "$conf" ]; then
  echo "[bitcoinGUI] Existing bitcoin.conf preserved (environment changes do not rewrite it)."
  exit 0
fi
if [ -e "$conf" ] && [ ! -f "$conf" ]; then
  echo "[bitcoinGUI] Refusing to replace non-regular bitcoin.conf" >&2
  exit 1
fi
profile="${BITCOIN_PROFILE:-standalone}"
case "$profile" in standalone|lightning) ;; *) echo "[bitcoinGUI] Invalid BITCOIN_PROFILE: $profile" >&2; exit 1 ;; esac
blocksdir="${BITCOIN_BLOCKSDIR:-}"
if [ -n "$blocksdir" ]; then
  case "$blocksdir" in /blockchain|/blockchain/*) ;; *) echo "[bitcoinGUI] BITCOIN_BLOCKSDIR must be /blockchain or a subdirectory" >&2; exit 1 ;; esac
  [ -d "$blocksdir" ] || { echo "[bitcoinGUI] Blocks dir missing: $blocksdir" >&2; exit 1; }
  [ -w "$blocksdir" ] || { echo "[bitcoinGUI] Blocks dir not writable: $blocksdir" >&2; exit 1; }
fi
rpcbind="${BITCOIN_RPC_BIND:-}"
allowip="${BITCOIN_RPC_ALLOWIP:-}"
zmqbind="${BITCOIN_ZMQ_BIND:-127.0.0.1}"
if [ -n "$rpcbind" ] || [ -n "$allowip" ]; then
  [ "$profile" = lightning ] && [ -n "$rpcbind" ] && [ -n "$allowip" ] || { echo "[bitcoinGUI] RPC bind and allowlist must both be set in lightning mode" >&2; exit 1; }
  case "$rpcbind" in 0.0.0.0|127.0.0.1) ;; *) echo "[bitcoinGUI] Invalid RPC bind" >&2; exit 1 ;; esac
  case "$allowip" in *[!0-9a-fA-F.:/]*) echo "[bitcoinGUI] Invalid RPC CIDR" >&2; exit 1 ;; esac
fi
case "$zmqbind" in 127.0.0.1|0.0.0.0) ;; *) echo "[bitcoinGUI] Invalid ZMQ bind" >&2; exit 1 ;; esac

tmp="$(mktemp /config/.bitcoin/.bitcoin.conf.XXXXXX)"
trap 'rm -f "$tmp"' EXIT
chmod 600 "$tmp"
{
  printf '# Generated once by bitcoinGUI. Subsequent launches preserve your edits.\n'
  printf '# See docs/NODE_PROFILES.md before using a Lightning backend.\n'
  printf 'prune=0\n'
  if [ "$profile" = lightning ]; then
    printf 'server=1\ntxindex=1\n'
    printf 'zmqpubrawblock=tcp://%s:28332\n' "$zmqbind"
    printf 'zmqpubrawtx=tcp://%s:28333\n' "$zmqbind"
    if [ -n "$rpcbind" ]; then
      printf 'rpcbind=%s\nrpcallowip=%s\n' "$rpcbind" "$allowip"
    fi
  else
    printf 'server=0\n'
  fi
  if [ -n "$blocksdir" ]; then printf 'blocksdir=%s\n' "$blocksdir"; fi
} > "$tmp"
# If a file was created concurrently, keep it rather than replacing it.
if [ -s "$conf" ]; then
  echo "[bitcoinGUI] bitcoin.conf populated elsewhere; preserving."
else
  mv -n "$tmp" "$conf"
  echo "[bitcoinGUI] Seeded bitcoin.conf for profile: $profile"
fi
trap - EXIT
