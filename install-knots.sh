#!/usr/bin/env bash
set -euo pipefail
VERSION="${1:?Provide pinned Knots version}"
ARCH="${2:-amd64}"
case "$VERSION" in
  *[!0-9A-Za-z._-]*|'') echo "Invalid version" >&2; exit 1 ;;
esac
case "$ARCH" in
  amd64) PLATFORM=x86_64-linux-gnu ;;
  arm64) PLATFORM=aarch64-linux-gnu ;;
  *) echo "Unsupported architecture: $ARCH" >&2; exit 1 ;;
esac
MAJOR="${VERSION%%.*}"
BASE="https://bitcoinknots.org/files/${MAJOR}.x/${VERSION}"
FILE="bitcoin-${VERSION}-${PLATFORM}.tar.gz"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
curl --fail --location --retry 3 --proto '=https' --tlsv1.2 --output SHA256SUMS "$BASE/SHA256SUMS"
curl --fail --location --retry 3 --proto '=https' --tlsv1.2 --output "$FILE" "$BASE/$FILE"
# Hash integrity check only; SHA256SUMS authenticity must be independently verified.
grep -F " $FILE" SHA256SUMS > expected-line
test "$(wc -l < expected-line)" -eq 1 || { echo "Expected one checksum entry" >&2; exit 1; }
sha256sum --check expected-line
mkdir extracted
tar -xzf "$FILE" -C extracted
test -x "extracted/bitcoin-${VERSION}/bin/bitcoin-qt"
install -d -m 755 /opt/bitcoin/bin
cp -a "extracted/bitcoin-${VERSION}/bin/." /opt/bitcoin/bin/
chmod -R a+rX /opt/bitcoin
printf '%s\n' "$VERSION" >/opt/bitcoin/VERSION
