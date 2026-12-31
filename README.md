# configs

Personal configurations. NixOS and Home Manager use a flake-parts + import-tree
configuration in `nix/`, with inputs pinned by [Tack](https://docs.manic.systems/tack/).

## Hosts and installation

- `legion-personal`: personal laptop.
- `thinkpad-work`: work laptop, with Disko, TPM2 and Lanzaboote.
- `tuxedo`: Intel personal laptop, with Disko, TPM2 and Lanzaboote.
- `work-mac`: inactive placeholder.

Boot a NixOS installer in UEFI mode and connect to the internet. Verify
`diskoConfig.device` in the host configuration matches the intended disk, then
run:

```bash
curl -fsSL https://raw.githubusercontent.com/e-ricus/configs/main/bootstrap/install -o install.sh
sudo bash install.sh <hostname>
```

The bootstrap script clones the repository's `main` branch, so the host
configuration must be available there first. **Disko erases the configured
disk**: check its model and device path and back up anything you need first.

## Post-boot
### Secure Boot and TPM2 (hosts with boot-lanzaboote)

The initial installation can contain unsigned boot files, and firmware may not
trust the new keys. Do not enable Secure Boot enforcement until the boot files
are signed and their signing certificate is trusted.

1. Keep a working recovery path and the LUKS passphrase. Check the firmware's
   key-management and Secure Boot recovery procedures; key changes can affect
   other operating systems and recovery media.
2. Boot the installed system with Secure Boot disabled and inspect:
   ```bash
   sudo sbctl status
   sudo sbctl verify
   ```
   Confirm keys exist, the active bootloader and generation images are signed,
   and understand which keys the firmware trusts. Some standalone kernel files
   are expected to be unsigned; consult the guide. If the status is unclear,
   stop.
3. Enroll the signing certificate using the firmware's key-management interface
   or the [Lanzaboote guide](https://nix-community.github.io/lanzaboote/).
   Some firmware can append a public certificate to the existing `db`; other
   enrollment methods require Setup Mode. Preserve required vendor and Microsoft
   keys, and don't clear keys without understanding the impact. The shared
   module also prepares automatic enrollment and can reboot automatically;
   verify its behavior and key bundle before using it. Back up signing keys
   securely.
   For firmware that supports appending a DER certificate, export the public
   key (never the private key) to the EFI partition:
   ```bash
   sudo openssl x509 -in /var/lib/sbctl/keys/db/db.pem -outform DER -out /boot/nixos-db.cer
   ```
   Append it to `db` rather than replacing existing entries, then check the
   enrolled certificates with `sudo mokutil --db`.
4. Only after confirming the installed bootloader is signed and its signing
   keys are enrolled, enable enforcement as required by the firmware. Boot
   successfully and verify `sudo sbctl status` reports Secure Boot enabled and
   Setup Mode disabled. If this cannot be verified, stop before TPM enrollment.
5. Identify the LUKS partition with `lsblk -f`. Once Secure Boot is in its final
   verified state, enroll TPM unlock using that partition (the path below is
   only an example):
   ```bash
   sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=0+7 /dev/nvme0n1p2
   ```
   Reboot to test automatic unlock and retain a tested recovery passphrase.
   PCR 0 or 7 can change after firmware or Secure Boot policy changes, requiring
   recovery and re-enrollment.

### Hibernation (Btrfs swapfile)

Resume from a Btrfs swapfile needs its physical offset. For the shared Disko
layout:

```bash
sudo btrfs inspect-internal map-swapfile -r /.swapvol/swapfile
```

Set the resume device and host-specific offset in the host configuration:

```nix
boot.resumeDevice = "/dev/mapper/crypted";
boot.kernelParams = ["resume_offset=<number>"];
```

Rebuild and reboot, then test hibernation and resume before enabling automatic
suspend-then-hibernate. Recalculate the offset whenever the disk is
repartitioned or the swapfile is recreated; don't copy it from another host.

## Rebuild and update

```bash
nos    # build and switch system + Home Manager
nob    # build without switching
ngc    # collect old generations
```

The  `bootstrap/install` pass these options when
building. Keep passing them on a fresh install or when rebuilding from a
generation that predates the local `ncro` binary-cache proxy:

Reminder to my self, if a system had a version before this, pass this options before building againg

```bash
--option extra-substituters https://cache.numtide.com \
--option extra-trusted-public-keys 'niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g='
```

They let Nix substitute packages with build-time network fetches from `cache.numtide.com`. Once the generation that
enables `ncro` is active, `localhost:8081` proxies that cache and a plain
rebuild can also work, but passing these options remains safe.

Tack pins and rebuild. Manually:

```bash
cd ~/configs/nix
tack look                 # preview updates
tack update               # update all pins (or name a pin)
tack tree                 # inspect locked inputs
tack dedup                # inspect duplicate inputs
sudo nixos-rebuild switch --flake .#$(hostname) \
  --option extra-substituters https://cache.numtide.com \
  --option extra-trusted-public-keys 'niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g='
```

Tack manages the pins; `nix flake update` does not update them.

## Layout

- `nix/flake.nix`: flake entry point; `nix/.tack/`: input declarations and lock.
- `nix/modules/`: automatically imported flake-parts modules; `_`-prefixed files
  are skipped. Hosts select NixOS modules; `users/ericus.nix` selects Home Manager modules.
- `nix/devshells/`: standalone language development shells.
- `bootstrap/`: installer scripts; `bin/`: utility scripts.
- `nvim/`, `helix/`, `emacs/`, `gram/`, `ideavim/`, `qmk/`: non-Nix configs.

Link non-Nix configs with `cd ~/configs && symlinkmanager link`; mappings are in
`symlink.conf`.
