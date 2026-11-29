# bitcoinGUI — Bitcoin Knots Qt Docker for Unraid

Self-hosted Bitcoin Knots Qt GUI via jlesage's browser desktop. **Code and image contain no wallets, seeds, private keys or RPC credentials.**

## Status
Initial hardened rebuild from the retired Docker-BitcoinKnotsGUI project. Source is now available in this **public GitHub repository**; manually reviewed images are distributed via the **public Docker Hub repository** `bmmbmm01/bitcoinknotsgui`. Public images contain executable code only, not wallets or credentials. **The image was built and published on October 31, 2026. Qt browser GUI, login, and synchronization were tested. Always verify wallet backups and upstream signatures before using it for funds.** Default Knots release: `29.4.3.knots20260508` (official bitcoinknots.org artifacts).

## Alternative native Debian / Ubuntu VM installation

For an OS + full blockchain + wallet stored together on a removable, encrypted physical SSD passed through to a PVE VM by disk ID, see [native-vm/README.md](native-vm/README.md). This separate setup installs Bitcoin Knots Qt **without Docker** and includes disk portability and recovery notes.

## Security and wallet model
- Prefer offline/hardware signing for long-term holdings; don't put long-term private keys into the browser GUI container.
- Only access HTTPS GUI from trusted LAN or VPN, **never port-forward port 5800**. Set a unique WEB_AUTHENTICATION_PASSWORD outside version control.
- Keep /config persistent and protected. Never publish wallet files, bitcoin.conf with secrets, cookies or backups.
- A stopped node needs time to catch up when restarted. A full archival node still stores all confirmed blocks, irrespective of Knots mempool relay policy.
- Verify official Knots release signatures before enabling automatic binary updates. **Local builds deliberately pin a version; GHCR staging candidates track upstream releases. Production upgrades require manual approval.**

## Build and publish to public Docker Hub
```sh
git clone https://github.com/bmartino1/bitcoinGUI.git
cd bitcoinGUI
docker build --build-arg KNOTS_VERSION=29.4.3.knots20260508 -t bmmbmm01/bitcoinknotsgui:29.4.3.knots20260508 .

# First verify the local build, GUI, release provenance, volumes and shutdown.
# docker run ... (see below)

# Then authenticate and publish the versioned tag:
docker login
docker push bmmbmm01/bitcoinknotsgui:29.4.3.knots20260508

# Optional: publish latest only after the versioned build passes testing:
docker tag bmmbmm01/bitcoinknotsgui:29.4.3.knots20260508 bmmbmm01/bitcoinknotsgui:latest
docker push bmmbmm01/bitcoinknotsgui:latest
```
Published Docker Hub tags: `29.4.3.knots20260508` and `latest` (same digest `sha256:f4a6b8d52c8d2d723c796a18f0afa2dce7a22db7e86b5bb1ba4c5f3cc2484ca5`).\n\nThe Dockerfile downloads official `SHA256SUMS` and checks the archive hash against it. **Important:** that alone is not an authenticated release signature, as the checksum list is downloaded from the same host. Validate `SHA256SUMS.asc` against official developer keys independently before relying on the image for wallet use. See `docs/SECURITY.md`.

## Unraid example
Create a protected appdata directory and a disk directory, replacing these examples with your actual paths. Set owner permissions appropriately; **do not chmod 777**.

```sh
docker run -d --name bitcoin-gui --restart unless-stopped \
  --stop-timeout 180 \
  -p 5800:5800 \
  -e USER_ID=99 -e GROUP_ID=100 \
  -e SECURE_CONNECTION=1 \
  -e WEB_AUTHENTICATION=1 \
  -e WEB_AUTHENTICATION_USERNAME=bitcoin \
  -e WEB_AUTHENTICATION_PASSWORD='SET_A_STRONG_UNIQUE_PASSWORD' \
  -v /mnt/user/appdata/bitcoin-gui:/config \
  -v /mnt/disks/bitcoin-blockchain:/blockchain \
  bmmbmm01/bitcoinknotsgui:29.4.3.knots20260508
```

Browse to `https://UNRAID-IP:5800` after confirming the container is accessible only from a trusted network. Self-signed TLS certificates may produce a browser warning; use a trusted TLS endpoint for remote access. Avoid storing passwords in shell history (use an env file with restricted permissions or the Unraid secret/config interface).

**Important storage detail:** The default node datadir is `/config/.bitcoin`. To place the large `blocks` directory on your HDD, add `blocksdir=/blockchain` to `/config/.bitcoin/bitcoin.conf` after confirming the option with this Knots build. The directory `/blockchain/blocks` will hold blockchain block files while chainstate and wallet remain under protected appdata. Ensure the mounted HDD is present before starting.

This defaults to a full node; it does not enable pruning. Blockchain synchronization can take significant time and space. HDD for blocks + SSD for chainstate is usually preferable to HDD for everything.

## Legacy Docker compatibility review
The retired Dockerfile included English UTF-8 locales, additional X11 runtime libraries, Mousepad for editing bitcoin.conf, and appdata GUI persistence. Those have been retained in a safer form. We intentionally removed the Ubuntu PPA, build-toolchain packages (official binaries are downloaded), unattended apt upgrades, `AUTOUPDATE`, passwordless sudo, recursive chmod 777, and the GUI restart loop. The baseimage provides application-user mapping and supervision. Qt should exit cleanly when closed, and Docker should stop cleanly via `docker stop`.

## First-run Bitcoin configuration profiles

The image can generate `/config/.bitcoin/bitcoin.conf` **only when it is absent or empty**. Nonempty user configurations are never overwritten. For a default full node, no extra variable is necessary. For future Lightning/LND integrations, set `BITCOIN_PROFILE=lightning` **on the first launch**; it seeds `server=1`, `txindex=1`, `prune=0` and loopback ZMQ endpoints. Set `BITCOIN_BLOCKSDIR=/blockchain` to keep blocks on a separate SSD mount.

These are *configuration seeding* variables, not continuous synchronization: changing them later does not rewrite an existing file. RPC authentication is not generated, and no RPC/ZMQ ports are published by default. A separate LND container requires deliberately configured internal Docker networking, suitable RPC authentication and matching ZMQ endpoints; do not expose those ports publicly.

See [Node Profiles / Lightning guide](docs/NODE_PROFILES.md) in the source repository for the detailed environment table and security model.

## Environment
| Name | Purpose |
| --- | --- |
| `KNOTS_VERSION` | Docker **build** argument, pinned by default |
| `USER_ID`, `GROUP_ID` | jlesage user mapping, configured at runtime |
| `SECURE_CONNECTION=1` | HTTPS for browser GUI |
| `WEB_AUTHENTICATION=1` | Require browser login |
| `WEB_AUTHENTICATION_USERNAME/PASSWORD` | Set unique credentials |
| `DISPLAY_WIDTH/HEIGHT` | GUI screen dimensions |

Port 5900 (native VNC) is not published. Bitcoin RPC (8332) is not published; bitcoin P2P (8333) is not published by default. You can add a P2P port mapping later after reviewing firewall rules.

## Upgrade
1. Stop container cleanly and back up your wallet securely.
2. Independently verify an official release and its signatures.
3. Rebuild using an explicit `KNOTS_VERSION` and rebuild/recreate the Docker image.
4. Do **not** overwrite /config or /blockchain when updating image.
5. Test recovery using a watch-only wallet before placing live funds at risk.

## Disaster recovery
Source: this public repository. Pull the public image from Docker Hub, or rebuild locally. Restore the separately backed up /config or wallet backup with owner-only permissions. Reuse existing /blockchain data when available, otherwise resync.

Old project used download-at-start, permission mode 777, and passwordless sudo. None of those mechanisms have been carried into this implementation.

## Public Docker Hub publishing policy
- Public image: `docker.io/bmmbmm01/bitcoinknotsgui`.
- Versioned tag: `29.4.3.knots20260508`; `latest` was published after GUI testing; prefer the explicit version tag for reproducibility.
- Docker Hub repository must be created as **public** in your Docker Hub account before pushing, if it doesn't exist yet.
- Public source, Git history, image layers and metadata are visible to anyone; never commit credentials or copy secrets into the build context.
- Public distribution does not mean the GUI should be exposed to the public Internet.
- Public Docker Hub images can be pulled without GitHub access; GHCR package visibility is managed separately from source visibility.
- Publishing is not automated; the Docker Hub login and push run on your Docker-capable machine.


## GHCR staging automation

AMD64 builds on main pushes, manual requests and the 28th of each month at 09:57 UTC resolve the latest official Knots release, verify its archive checksum using the existing installer, and record image metadata without starting Qt or a Bitcoin node. No wallets, blockchain data, credentials or host volumes are used. No production GUI or mainnet migration is tested. SHA256 integrity alone is not authenticated PGP verification; independently verify official signer fingerprints/signatures before using any candidate for funds. The Dockerfile default remains pinned for intentional local builds. GHCR latest and dev are identical staging aliases; scheduled/manual runs create dated snapshots and evidence releases. Actions evidence lasts 90 days and recognized historical versions/releases are eligible for cleanup after 365 days. GHCR staging images can be made public independently through package settings after reviewing their contents. Public packages can be pulled anonymously; private packages require authorized registry credentials. Docker Hub and native VM upgrades remain manual.

```sh
docker pull ghcr.io/bmartino1/bitcoingui:latest
```

See [GHCR maintenance](docs/GHCR.md) for the build-only workflow and promotion policy.

Never automatically rewrite bitcoin.conf, enable reindex/reindex-chainstate/rescan, change pruning or indexes, or restart a production node as part of CI. Review upstream release notes and options before upgrading; back up wallets securely and stop cleanly. A new binary may require database migration or verification despite unchanged configuration. Do not downgrade against migrated data without checking compatibility.
