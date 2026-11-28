# configs

Personal configurations. NixOS and Home Manager use a flake-parts + import-tree
configuration in `nix/`, with inputs pinned by [Tack](https://docs.manic.systems/tack/).

## Hosts and installation

- `legion-personal`: personal laptop.
- `thinkpad-work`: work laptop, with Disko, TPM2 and Lanzaboote.
- `work-mac`: inactive placeholder.

Boot a NixOS installer in UEFI mode and connect to the internet. For the
ThinkPad, verify `diskoConfig.device` in its host configuration matches the
intended disk, then run:

```bash
curl -fsSL https://raw.githubusercontent.com/e-ricus/configs/main/bootstrap/install -o install.sh
sudo bash install.sh thinkpad-work
```

## Post-boot
### TPM2 + Secure Boot (hosts with boot-lanzaboote)

```
# Auto-unlock LUKS via TPM2
sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=0+7 /dev/nvme0n1p2   # your LUKS partition
# Enable Secure Boot in UEFI, then verify:
sudo sbctl status
```

### Hibernation (btrfs swapfile)

Resume from a swapfile needs its physical offset. With the disko layout the swapfile is /.swapvol/swapfile:

```
sudo btrfs inspect-internal map-swapfile -r /.swapvol/swapfile
```

Put the number in the host config (see nix/modules/hosts/thinkpad-work/default.nix) and rebuild:

```
boot.resumeDevice = "/dev/mapper/crypted";
boot.kernelParams = ["resume_offset=<number>"];
```

Redo this whenever the disk is re-partitioned or the swapfile is recreated.

```

## Rebuild and update

```bash
nos    # build and switch system + Home Manager
nob    # build without switching
ngc    # collect old generations
```

Tack pins and rebuild. Manually:

```bash
cd ~/configs/nix
tack look                 # preview updates
tack update               # update all pins (or name a pin)
tack tree                 # inspect locked inputs
tack dedup                # inspect duplicate inputs
sudo nixos-rebuild switch --flake .#$(hostname)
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
