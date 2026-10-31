# Physical SSD custody and PVE VM disaster recovery

## Threat model
- **Physical theft/loss:** use LUKS full-disk encryption with a strong passphrase; protect the passphrase and recovery key separately.
- **Guest compromise:** updates, least-privilege bitcoin user, no remote GUI, no SSH by default, never forward RPC.
- **Host compromise:** PVE host administrators can access VM memory and storage while VM is running; LUKS does not protect against a malicious hypervisor.
- **Blockchain integrity:** run a validating Knots node; on first sync, ensure enough capacity for an archival chain.
- **Wallet custody:** a VM wallet is an online/hot wallet while unlocked and connected. For meaningful holdings use separate offline signing keys and watch-only wallet.
- **Backup:** encrypted wallet/descriptor/seed recovery copies independent of SSD. Confirm restoration before trusting meaningful funds.

## Physical move procedure
Shut down Knots → guest OS → confirm VM stopped on PVE → detach SSD only with equipment safely powered down. On a new host, verify by-id and UEFI boot options before reattachment. Do not assign the same disk to multiple running VMs or mount it from PVE while assigned to the guest.

## Important portability detail
VM BIOS/UEFI variables and VM hardware configuration reside in PVE, not wholly on the SSD. Backup the VM configuration and EFI vars, and consider a portable EFI fallback boot entry; test boots on spare hardware. Hardware-specific drivers and VM disk device naming may change. Use filesystem UUIDs rather than /dev/sdX inside /etc/fstab.
