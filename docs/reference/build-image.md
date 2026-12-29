# build-alarm-img.sh

Builds an Arch Linux ARM (aarch64) SD card image for the Raspberry Pi 4.

## Overview

Runs as root on an x86_64 Arch Linux host or virtual machine. No SD card is
needed during the build. Packages are installed inside the image with
`qemu-user-static` and `arch-chroot`, so the image's own `pacman` runs with
signature checks and hooks.

## Usage

```bash
sudo ./build-alarm-img.sh [image-size] [output-file]
```

| Argument | Default | Description |
|----------|---------|-------------|
| `image-size` | `4G` | Image size (`truncate -s` syntax). The root partition grows to fill the card on first boot |
| `output-file` | `alarm-rpi4.img` | Image path. The compressed copy is `<output-file>.zst` |

## Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `NEW_USER` | `archuser` | User created in group `wheel` with `sudo` |
| `AUTHORIZED_KEYS` | `./authorized_keys` next to the script | SSH public keys installed for `NEW_USER` |
| `COMPRESS` | `1` | `1` writes `<output-file>.zst` |
| `ZSTD_LEVEL` | `19` | zstd compression level |

## Prompts

| Prompt | Value |
|--------|-------|
| `Password for <NEW_USER> and root:` | Password for `NEW_USER` (used by `sudo`) and `root`. Stored as a SHA-512 crypt hash |
| `Repeat:` | Same password |

## Build Steps

| Step | Effect |
|------|--------|
| `check_prereqs` | Root, `AUTHORIZED_KEYS` and `keys/archlinuxarm-build-system.asc` present, valid `NEW_USER` |
| `prompt_password` | Reads and hashes the password |
| `install_deps` | Host packages: `dosfstools e2fsprogs libarchive util-linux curl uboot-tools arch-install-scripts qemu-user-static qemu-user-static-binfmt openssl zstd gnupg` |
| `setup_binfmt` | Ensures the `qemu-aarch64` binfmt handler is registered |
| `fetch_tarball` | Downloads `ArchLinuxARM-rpi-aarch64-latest.tar.gz` and its `.sig`; `gpgv` verifies it against the committed Arch Linux ARM Build System key, whose fingerprint must equal `68B3537F39A313B3E574D06777193F152BDBE6A6`. A cached tarball is reused only if it verifies; the build stops if a fresh download does not |
| `create_image` | Image file created mode `0600`; MBR: 512 MiB FAT32 `BOOT`, rest ext4 `ROOT` |
| `populate_image` | Extracts the tarball with `bsdtar`; moves `/boot` to the FAT partition |
| `install_packages` | In the image: `pacman-key --init`, `--populate archlinuxarm`, `pacman -Syu sudo cloud-guest-utils python`, cache cleared |
| `setup_sudo` | `/etc/sudoers.d/10-wheel`: `%wheel ALL=(ALL:ALL) ALL`, checked with `visudo` |
| `create_user` | `NEW_USER` with home, group `wheel`, `~/.ssh/authorized_keys` (`0600`) |
| `set_passwords` | Same hash for `NEW_USER` and `root` |
| `disable_default_user` | `alarm`: password locked, account expired, shell `nologin` |
| `harden_sshd` | `/etc/ssh/sshd_config.d/01-keys-only.conf`: `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PermitRootLogin prohibit-password`; validated with `sshd -t` |
| `install_grow_service` | `grow-rootfs.service`: on first boot runs `growpart` and `resize2fs`, then writes `/var/lib/grow-rootfs.done` |
| `fix_boot_refs` | `fstab`, `cmdline.txt` or `boot.txt`/`boot.scr` use the image's `PARTUUID`s |
| `trim_image` | `fstrim` so freed blocks compress to nothing |
| `compress_image` | `zstd -T0 -<ZSTD_LEVEL>`; output mode `0600` |

## Output

```
Done: /path/to/<output-file>
Compressed: /path/to/<output-file>.zst
```

Signature failure:

```
Error: ArchLinuxARM-rpi-aarch64-latest.tar.gz: PGP signature check FAILED (tampered or incomplete download).
```

Other failures:

```
BUILD FAILED (exit <n>): <output-file> is incomplete and was not compressed. See the error above.
```

## Image Contents

| Item | Value |
|------|-------|
| Users | `root`, `NEW_USER` (same password); `alarm` disabled |
| SSH | Key-only; host keys generated on first boot |
| Extra packages | `sudo`, `cloud-guest-utils`, `python` |
| First boot | Root partition and filesystem grow to fill the card |
| Pacman keyring | Initialised at build time; `site.yml` replaces it per host |

The image contains password hashes and `authorized_keys`. Both files are owner-only (`0600`) and git-ignored.

## See Also

- [Your First Pi](../tutorials/first-pi.md)
- [Playbooks](playbooks.md)
