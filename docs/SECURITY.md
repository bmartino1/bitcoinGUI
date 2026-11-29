# Security / pre-production checklist

This is an initial code migration, **not a tested Bitcoin custody product**.

1. Verify the Knots release hash manifest's PGP signatures independently from known official signer key fingerprints. The installer performs SHA256 integrity checks only. The manifest's .asc file is available alongside binaries at bitcoinknots.org.
2. Confirm the base image is current, digest-pin before production, scan dependencies and rebuild intentionally.
3. Test Qt launch, application ownership and shutdown semantics on Unraid. Do not assume closing Qt quits the entire GUI container; use Docker Stop with 180-second timeout.
4. Restrict ingress to trusted LAN/VPN; use SECURE_CONNECTION=1, WEB_AUTHENTICATION=1 and a strong unique password. Do not publicly expose 5800, 5900, RPC port 8332.
5. Avoid storing seed/private keys in a container if cold storage is the aim. Use a watch-only wallet, offline signing or hardware wallet.
6. Confirm Bitcoin Core/Knots datadir, blocksdir and walletdir semantics on the exact build before restoring data.
7. Ensure /blockchain is mounted from the intended HDD, not an accidental empty local path. Confirm filesystem ownership without chmod 777.
8. Encrypt and maintain independent offline backups of wallet keys, wallet descriptors and recovery instructions. Never commit or push them.
9. Stop Bitcoin cleanly before filesystem-level copies of its databases. Test restoration.
10. Knots policy changes do not eliminate confirmed blockchain history from archival full-node storage.

GHCR staging builds are automated, but no running node or native installation is upgraded automatically. Promote and deploy a candidate only after upstream signature verification and compatibility review.
