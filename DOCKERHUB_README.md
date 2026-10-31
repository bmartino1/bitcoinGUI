# Bitcoin Knots GUI — Docker Web Desktop

**Image:** `bmmbmm01/bitcoinknotsgui`  
**Bitcoin Knots target release:** `29.4.3.knots20260508`  
**Platform:** Linux x86-64 (amd64)  
**GUI:** Bitcoin Knots Qt in a browser-accessible desktop, based on `jlesage/baseimage-gui`

> **Release status:** The image **built successfully on Debian 13 using Docker build host networking**. Its first GUI launch exited because of a missing Qt shared library. A dependency fix is committed but must be rebuilt and tested; do not assume this tag has been published or is ready for wallet use until verified.

## What is this?

An independently packaged Bitcoin Knots desktop node for users who prefer to manage their own Bitcoin verification and wallet interface on their own hardware. The graphical `bitcoin-qt` application runs inside a Docker container; its desktop is viewed in a web browser.

This project is **not affiliated with or endorsed by the Bitcoin Knots developers**. Knots binaries are obtained from the official Bitcoin Knots website. Bitcoin Knots transaction-relay policy does **not** remove confirmed transactions from the blockchain or dramatically reduce archival disk requirements.

**The Docker image contains application software only.** Blockchain databases, wallet files and settings must live in persistent storage outside the image.

## Pull

After the image is successfully published:

```bash
docker pull bmmbmm01/bitcoinknotsgui:29.4.3.knots20260508
```

Use a versioned tag to make upgrades intentional. The `latest` tag should only be used if explicitly published after testing.

## GUI features and compatibility

The image includes a UTF-8 locale, additional Qt/X11 libraries, and Mousepad (a graphical text editor) for local configuration work. Browser authentication and HTTPS use the jlesage GUI base-image environment variables. The node is version-pinned and is not automatically updated at startup.

## First-run Bitcoin configuration profiles

The image can generate `/config/.bitcoin/bitcoin.conf` **only when it is absent or empty**. Nonempty user configurations are never overwritten. For a default full node, no extra variable is necessary. For future Lightning/LND integrations, set `BITCOIN_PROFILE=lightning` **on the first launch**; it seeds `server=1`, `txindex=1`, `prune=0` and loopback ZMQ endpoints. Set `BITCOIN_BLOCKSDIR=/blockchain` to keep blocks on a separate SSD mount.

These are *configuration seeding* variables, not continuous synchronization: changing them later does not rewrite an existing file. RPC authentication is not generated, and no RPC/ZMQ ports are published by default. A separate LND container requires deliberately configured internal Docker networking, suitable RPC authentication and matching ZMQ endpoints; do not expose those ports publicly.

See [Node Profiles / Lightning guide](docs/NODE_PROFILES.md) in the private source repository for the detailed environment table and security model.

## Quick start (Unraid or Linux Docker host)

Create persistent folders first. Replace these sample paths with your actual SSD/HDD mounts, and verify both paths are mounted before launching. Do **not** apply `chmod 777`.

Create a private environment file outside your Git repository:

```ini
# Example: /root/bitcoin-gui.env  (owner-readable only)
USER_ID=99
GROUP_ID=100
SECURE_CONNECTION=1
WEB_AUTHENTICATION=1
WEB_AUTHENTICATION_USERNAME=bitcoin
WEB_AUTHENTICATION_PASSWORD=REPLACE_WITH_A_LONG_UNIQUE_PASSWORD
```

Then run:

```bash
docker run -d \
  --name bitcoin-gui \
  --restart unless-stopped \
  --stop-timeout 180 \
  --env-file /root/bitcoin-gui.env \
  -p 5800:5800 \
  -v /mnt/user/appdata/bitcoin-gui:/config \
  -v /mnt/disks/bitcoin-blockchain:/blockchain \
  bmmbmm01/bitcoinknotsgui:29.4.3.knots20260508
```

Open `https://YOUR-DOCKER-HOST:5800` **only on a trusted LAN or VPN**. HTTPS may initially use a self-signed certificate. Do not forward this port from your router or expose the GUI directly to the internet.

The example `USER_ID=99` and `GROUP_ID=100` are common on Unraid. Use the actual intended account IDs and file ownership on other Linux hosts.

### Storage layout

| Container path | Purpose | Recommended storage |
| --- | --- | --- |
| `/config` | Bitcoin configuration, chainstate, wallet data, GUI settings | Protected persistent SSD/appdata |
| `/blockchain` | Optional separate block-file location | Dedicated 2 TB SSD or larger |

The application defaults to `-datadir=/config/.bitcoin`. To place block files on the separate disk, add `blocksdir=/blockchain` to `/config/.bitcoin/bitcoin.conf` **only after confirming the option with the installed release**. The `blocks` subdirectory will be created beneath the configured blocks directory. The chainstate and wallets remain under `/config/.bitcoin` unless separately configured.

A full archival node requires substantial free space and synchronization time. The image does not enable pruning by default. Your 2 TB SSD can be used for the blockchain, but monitor available capacity.

## Exposed services

| Port | Purpose | Policy |
| --- | --- | --- |
| TCP 5800 | Browser desktop | Trusted LAN/VPN only; authentication and TLS required |
| TCP 5900 | Native VNC | Not published |
| TCP 8332 | Bitcoin RPC | Not published |
| TCP 8333 | Bitcoin peer-to-peer | Not published by default; optional after firewall review |

**Public Docker Hub repository ≠ public-facing wallet GUI.** The image may be public, but the running wallet interface should remain private.

## Wallet and offline security

- Prefer a watch-only wallet with offline or hardware-device signing for substantial long-term funds.
- Never put seed phrases, private keys, RPC passwords, wallet databases or recovery information in a Dockerfile, Docker image, Git repository or public issue.
- Encrypt and securely back up wallet/recovery data separately from the node's blockchain.
- Use a strong browser password and protect the host and persistent volumes.
- Allow time for a clean shutdown before unplugging or moving a blockchain disk.
- A stopped container can be restarted later; the node must synchronize blocks missed while offline.
- Image downloads are not a substitute for verifying Bitcoin Knots release signatures.

## Updating

1. Back up wallet data safely and stop the running container.
2. Verify the exact upstream Bitcoin Knots release and its signatures.
3. Pull the new **versioned** image once published.
4. Recreate the container using the same persistent volume mounts.
5. Verify wallet functionality, synchronization and logs before treating the upgrade as complete.

The project intentionally avoids silent automatic upgrades of wallet/node software.

## Support and references

- [Docker Hub — bmmbmm01/bitcoinknotsgui](https://hub.docker.com/r/bmmbmm01/bitcoinknotsgui)
- [Official Bitcoin Knots website](https://bitcoinknots.org/)
- [Bitcoin Knots GitHub](https://github.com/bitcoinknots/bitcoin)
- [jlesage GUI base image](https://github.com/jlesage/docker-baseimage-gui)

The source repository is private. The public Docker Hub description is maintained separately in `DOCKERHUB_README.md`.

**Disclaimer:** Self-custody carries a risk of permanent financial loss. This container is not a substitute for secure offline key management, independent backups or careful verification.
