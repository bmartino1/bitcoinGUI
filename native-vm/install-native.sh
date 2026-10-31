#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# For Debian 13 / Ubuntu LTS guest. No PVE disk operations or formatting here.
VERSION="${KNOTS_VERSION:-29.4.3.knots20260508}"
case "$VERSION" in
  *[!0-9A-Za-z._-]*|'') echo "Invalid version" >&2; exit 1 ;;
esac
if [ "$(id -u)" -ne 0 ]; then echo "Run as root via sudo" >&2; exit 1; fi
if [ "$(dpkg --print-architecture)" != amd64 ]; then
  echo "This script currently supports amd64 only" >&2; exit 1
fi
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
  ca-certificates curl tar coreutils libxcb1 libxcb-shape0 libxcb-xinerama0 \
  libxcb-randr0 libxcb-render-util0 libxcb-keysyms1 libxcb-image0 \
  libxcb-icccm4 libxcb-cursor0 libxkbcommon-x11-0 libfontconfig1 \
  libfreetype6 libgl1 libegl1 libdbus-1-3 libx11-xcb1 \
  libxrender1 libxext6 libxfixes3 libxi6 mousepad xdg-utils

# Binary and checksum come from the official upstream HTTPS host. This is a
# transport/integrity check, not independent PGP signature verification.
BASE="https://bitcoinknots.org/files/${VERSION%%.*}.x/${VERSION}"
FILE="bitcoin-${VERSION}-x86_64-linux-gnu.tar.gz"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
curl --fail --location --retry 3 --proto '=https' --tlsv1.2 -o SHA256SUMS "$BASE/SHA256SUMS"
curl --fail --location --retry 3 --proto '=https' --tlsv1.2 -o "$FILE" "$BASE/$FILE"
grep -F " $FILE" SHA256SUMS > expected
[ "$(wc -l < expected)" -eq 1 ] || { echo "Missing/duplicate hash" >&2; exit 1; }
sha256sum -c expected
mkdir extracted
tar -xzf "$FILE" -C extracted
test -x "extracted/bitcoin-${VERSION}/bin/bitcoin-qt"
mkdir -p "/opt/bitcoin-knots/${VERSION}"
cp -a "extracted/bitcoin-${VERSION}/bin/." "/opt/bitcoin-knots/${VERSION}/"
chmod -R a+rX "/opt/bitcoin-knots/${VERSION}"
ln -sfn "/opt/bitcoin-knots/${VERSION}/bitcoin-qt" /usr/local/bin/bitcoin-qt
ln -sfn "/opt/bitcoin-knots/${VERSION}/bitcoin-cli" /usr/local/bin/bitcoin-cli

if ldd /usr/local/bin/bitcoin-qt | grep -q "not found"; then
  ldd /usr/local/bin/bitcoin-qt
  echo "Unresolved runtime libraries" >&2
  exit 1
fi

if ! id bitcoin >/dev/null 2>&1; then
  useradd --create-home --shell /bin/bash bitcoin
fi
install -d -m 700 -o bitcoin -g bitcoin /home/bitcoin/.bitcoin
install -d -m 755 /usr/local/share/bitcoin-knots
install -m 644 "$SCRIPT_DIR/bitcoin.conf.example" /usr/local/share/bitcoin-knots/bitcoin.conf.example
cat <<'EOF' >/usr/share/applications/bitcoin-knots.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=Bitcoin Knots Qt
Exec=/usr/local/bin/bitcoin-qt -datadir=/home/bitcoin/.bitcoin
Terminal=false
Categories=Network;Finance;
EOF
chmod 644 /usr/share/applications/bitcoin-knots.desktop
echo "Installed Knots $VERSION. Next: verify upstream PGP signature, configure disk encryption/wallet and launch within a graphical session."
