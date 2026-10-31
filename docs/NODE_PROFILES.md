# Bitcoin Knots first-run node profiles

The image offers **one-time** generation of `/config/.bitcoin/bitcoin.conf` when the file is missing or empty. **A nonempty file is always preserved.** The first start with an old empty config creates the selected profile. Existing operator modifications are not changed.

## Environment variables

| Variable | Default | Meaning |
| --- | --- | --- |
| `BITCOIN_PROFILE` | `standalone` | `standalone` or `lightning` |
| `BITCOIN_BLOCKSDIR` | unset | `/blockchain` for separately mounted SSD block files |
| `BITCOIN_RPC_BIND` | unset | Optional Lightning RPC listener `127.0.0.1` or `0.0.0.0`, requires allowlist |
| `BITCOIN_RPC_ALLOWIP` | unset | Required CIDR if RPC bind is specified (e.g. `172.30.50.0/24`) |
| `BITCOIN_ZMQ_BIND` | `127.0.0.1` | `127.0.0.1` for same namespace or `0.0.0.0` for trusted Docker-only networking |

### Standalone: wallet and full archival blockchain

```ini
# Generated on first start
prune=0
server=0
```

Recommended for a private browser wallet not currently serving Lightning.

### Lightning backend: full archival + index + local notifications

```ini
# Generated on first start
prune=0
server=1
txindex=1
zmqpubrawblock=tcp://127.0.0.1:28332
zmqpubrawtx=tcp://127.0.0.1:28333
```

Run Docker with `-e BITCOIN_PROFILE=lightning` *on the first run*. Keep GUI port 5800 on a trusted LAN/VPN.

**Important:** `127.0.0.1` is inside the Bitcoin container, not inside a separate LND container. If LND is in a separate Docker container, use a dedicated private Docker bridge network and explicit RPC/ZMQ binding. You can set `BITCOIN_RPC_BIND=0.0.0.0`, `BITCOIN_RPC_ALLOWIP=172.30.50.0/24`, and `BITCOIN_ZMQ_BIND=0.0.0.0` only on a **fresh/empty config**. Restrict RPC access with firewall/Docker network isolation; do not publish 8332, 28332 or 28333 to your LAN or Internet. These environment settings are for generating config, not runtime hot-reloads.

RPC still requires authentication. Use cookie auth for a local process with appropriately shared protected cookie and matching filesystem permissions, or create `rpcauth` credentials separately for networked LND connections. **No default RPC username/password are generated or baked into the image.** ZMQ messages are not authenticated or encrypted; keep them on a dedicated trusted container network.

You must configure LND's own `bitcoind.rpchost`, authentication, `bitcoind.zmqpubrawblock`, and `bitcoind.zmqpubrawtx` to match this node. LND can operate without `txindex=1` in modern releases; this profile intentionally enables it for general index use. Enabling `txindex` after chain sync can require lengthy index building.

**Do not add `daemon=1`**: `bitcoin-qt` is the foreground application supervised by the GUI container. `onlynet=onion` should not be applied casually: it requires working Tor setup. A full node need not be an archive node for every Lightning implementation, but this profile deliberately retains full chain data.

### Dedicated 2 TB SSD

Mount the host SSD into `/blockchain` and specify `-e BITCOIN_BLOCKSDIR=/blockchain` on the first launch. A missing or unwritable path causes startup to fail rather than silently downloading blocks into the small container volume. The `/config` volume still stores chainstate, wallet files, authentication cookie and GUI settings: protect and back up wallet data separately.

### Existing user configuration and profile changes

The first-run script **does not change an existing nonempty bitcoin.conf**. To change profile after first run, stop the container cleanly and edit `/config/.bitcoin/bitcoin.conf` manually using the GUI editor, or safely edit it on the host while the container is stopped. Do not delete an established config unless you have copied it elsewhere and reviewed it.

After first launch, inspect the generated settings:

```sh
docker exec bitcoin-gui-test cat /config/.bitcoin/bitcoin.conf
```

Changing `bitcoin.conf` requires restarting the Bitcoin application for most settings to apply. Validate exact network settings and release behavior before running a funded Lightning node.

## Primary references

- https://github.com/lightningnetwork/lnd/blob/master/docs/INSTALL.md
- https://github.com/lightninglabs/docs.lightning.engineering/blob/master/lightning-network-tools/lnd/run-lnd.md
- https://github.com/bitcoin/bitcoin/blob/master/doc/bitcoin-conf.md
- https://github.com/bitcoin/bitcoin/blob/master/doc/zmq.md
