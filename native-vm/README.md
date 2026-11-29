# Native Debian / Ubuntu Bitcoin Knots VM — removable SSD

This is **not Docker and not an LXC**. It is a dedicated Proxmox VE **VM** with a physical SSD passed through by stable `/dev/disk/by-id` identity. For a genuinely portable disk containing **OS + blockchain + wallet**, install the guest OS **onto that SSD**. A VM boot disk stored on PVE plus a by-id data SSD is not self-contained.

**Important:** Disk-by-id is a host device identity, not encryption or a backup. Physical access to the disk can expose wallet data unless the guest disk is encrypted.

## Recommended layout

- PVE host owns no filesystem on the passthrough SSD; it passes the **entire physical disk** to the VM.
- Debian 13 or Ubuntu LTS installed on the passed-through SSD, preferably GPT/UEFI and LUKS2 full-disk encryption (unencrypted ESP/boot as required), with ext4 inside LUKS. The VM's EFI variable storage remains in PVE: keep a recovery copy or ensure a fallback EFI bootloader for use on other hardware.
- One encrypted disk houses `/`, `/home/bitcoin`, `/home/bitcoin/.bitcoin`, and optionally any encrypted backup exports. No Docker required.
- Bitcoin Knots Qt runs in the guest locally with an XFCE desktop. Access via **PVE console**. No public VNC/RDP/Web port, RPC or SSH is enabled by these scripts.
- Keep signing keys on separate offline hardware, or use a watch-only wallet for higher value funds. Wallet encryption and external encrypted recovery backups are still essential.

## 1. PVE disk identification (HOST ONLY)

**Do not copy a sample disk identifier verbatim. Identify the right physical drive.** Disconnect or back up anything valuable first.

```bash
lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,FSTYPE,MOUNTPOINTS
ls -l /dev/disk/by-id/
readlink -f /dev/disk/by-id/ata-REPLACE_WITH_REAL_SSD_ID
```

Make sure the device is not the PVE root disk, ZFS member, or otherwise in use. The below is an **example**, not an auto-discovery script:

```bash
# Example: VMID 220; SSD id replaced by your own. Never issue until verified.
qm set 220 -scsi0 /dev/disk/by-id/ata-REPLACE_WITH_REAL_SSD_ID
qm set 220 -boot order=scsi0
```

Create the VM with **OVMF (UEFI)**, appropriate q35 chipset and EFI vars disk, then mount a Debian 13/Ubuntu LTS installer ISO in the VM. Install directly onto the **whole passed-through disk**, not onto PVE host storage. Use an encrypted install if feasible; save the LUKS recovery key offline. While the guest has this disk, **do not mount or modify it simultaneously on the PVE host**.

Physical-disk passthrough is not identical to controller PCI passthrough; performance, SMART visibility and boot portability differ. If you want easy physical boot on another machine, test it before relying on that recovery path. Never hot-unplug a running VM's disk.

## 2. Install a minimal graphical OS

Install Debian 13 or Ubuntu LTS with XFCE desktop or install the desktop after the base OS. Use a non-root administrator for OS maintenance, and a dedicated **non-sudo** `bitcoin` user for Qt and wallet data. The supplied setup script installs core dependencies and a locked-down application user. It does not install a network GUI server.

```bash
sudo apt update
sudo apt install -y git curl ca-certificates
git clone https://github.com/bmartino1/bitcoinGUI.git
cd bitcoinGUI/native-vm
sudo bash ./install-native.sh
```

The script downloads the pinned Linux binary and verifies SHA256 against the upstream manifest. **That manifest is not authenticated by a PGP signature here**. Verify the release signers and signed manifest independently before using with valuable funds. See `docs/SECURITY.md` in the parent repository.

Then log into the local XFCE desktop as the dedicated `bitcoin` user (unlock account/set password first, via `sudo passwd bitcoin`, if local GUI login is desired). Alternatively use a separate low-privilege desktop user and intentionally grant access to the wallet directory, but do not loosen permissions broadly.

```bash
sudo -u bitcoin -H /usr/local/bin/bitcoin-qt -datadir=/home/bitcoin/.bitcoin
```

Do not start as root. Do not enable auto-login or auto-start the wallet until physical security and remote-console access are reviewed.

## 3. Wallet + node configuration

The supplied **example** is at `bitcoin.conf.example`. It deliberately does **not** enable RPC, ZMQ or credentials. Copy it for first use:

```bash
sudo -u bitcoin install -m 600 /usr/local/share/bitcoin-knots/bitcoin.conf.example /home/bitcoin/.bitcoin/bitcoin.conf
```

If you plan to connect LND or other components, review the repo's `docs/NODE_PROFILES.md` and design a dedicated trusted RPC+ZMQ interface with authentication; a PVE console alone does not secure an exposed RPC port. The blockchain does not require Lightning to be installed.

## 4. Offline and recovery workflow

1. Stop Bitcoin Qt from its GUI and wait for shutdown. `sync`, then shut down the **guest** gracefully using `sudo systemctl poweroff`.
2. Confirm PVE reports the VM stopped. Only then shut down hardware and physically remove the SSD.
3. Store SSD in protected storage. LUKS protects data at rest only while locked; wallet encryption and separate backups provide additional layers.
4. For revival in PVE, reattach the same SSD and update the host's by-id mapping if the controller/enclosure changes; verify ID before starting VM.
5. For a different computer, boot the SSD with a compatible UEFI system; bootloader/graphics drivers may require recovery. A PVE VM configuration is not stored on the SSD.
6. Keep wallet recovery information separately encrypted and offline. A lost or failed SSD without backups may permanently lose funds; a block database can be resynchronized.

## Checks

```bash
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINTS
ls -l /home/bitcoin/.bitcoin
/usr/local/bin/bitcoin-qt --version  # run under a graphical session if required by Qt
ss -lntp                      # check no unexpected RPC, VNC or RDP listener
```

The disk can be detached only when the guest and host are shut down appropriately. **Scripts are provided for reproducibility, not yet tested on your VM.**
