# Playbooks

The Ansible playbooks in `ansible/`, the hosts they target and what they change.

## Overview

Run every playbook from the `ansible/` directory. Hosts come from
`inventories/local/hosts.ini` (see [Inventory](inventory.md)). All playbooks
use `become` (sudo) unless stated.

| Playbook | Hosts | Roles / plays | Changes hosts |
|----------|-------|---------------|---------------|
| `site.yml` | `pis` | 3 plays (below) | Yes |
| `harden.yml` | `pis` | `cis_l1` | Yes |
| `podman.yml` | `containers`, `minecraft` | `podman`, `minecraft` | Yes |
| `media.yml` | `media` | `nfs_mounts`, `whipper`, `makemkv` | Yes |
| `monitoring.yml` | `pis` | `healthchecks` | Yes, and creates checks on Healthchecks.io |
| `lynis.yml` | `pis` | 5 tasks | Installs `lynis`; otherwise read-only |
| `migrate-legacy-docker.yml` | `legacy` | 19 tasks | Temporary files in `/var/tmp` only |

## site.yml

Baseline for every Pi built with `build-alarm-img.sh`.

| Play | Effect |
|------|--------|
| Set hostname | Sets the hostname from `pi_hostname` (default: inventory name); maps it to `127.0.1.1` in `/etc/hosts`; enables mDNS and disables LLMNR in `systemd-resolved`; enables mDNS on wired links; renews the DHCP lease when the name changes |
| Re-initialise pacman keyring | Once per host: waits for NTP sync, deletes `/etc/pacman.d/gnupg`, runs `pacman-key --init` and `--populate archlinuxarm`, writes `/var/lib/pacman-keyring-reinit.done`. Every run: asserts one local master key and the Arch Linux ARM packager keys |
| Verify Pi image baseline | Read-only assertions: Arch Linux on `aarch64`; `sshd -T` shows password and keyboard-interactive login off and root login key-only; `alarm` account expired; reports first-boot resize and root filesystem size |

**Example**:

```bash
ansible-playbook site.yml --limit pi1
```

## harden.yml

Applies role `cis_l1` (CIS Level 1 controls adapted from the Ubuntu/Debian
benchmark). Each area has a tag.

| Tag | Area |
|-----|------|
| `filesystem` | `/tmp`, `/dev/shm` mount options; blocked kernel modules |
| `sysctl` | Kernel and network parameters |
| `coredumps` | Core dump limits |
| `services` | Stops and disables unneeded services that are installed |
| `time` | `systemd-timesyncd` |
| `firewall` | nftables default-deny inbound |
| `ssh` | sshd drop-in, banner, key file permissions |
| `accounts` | Password quality, lockout, ageing, umask, shell timeout |
| `sudo` | `use_pty`, log file, timeout |
| `logging` | Persistent, size-capped journal |
| `permissions` | Banners, account file permissions, world-writable report |
| `mac` | Reports active Linux security modules (no changes) |

**Example**:

```bash
ansible-playbook harden.yml --check --diff
ansible-playbook harden.yml --tags ssh,firewall
```

## podman.yml

| Play | Hosts | Tag | Role |
|------|-------|-----|------|
| Podman | `containers` | `podman` | [podman](../../ansible/roles/podman/README.md) |
| Minecraft server | `minecraft` | `minecraft` | [minecraft](../../ansible/roles/minecraft/README.md) (depends on `podman`) |

## media.yml

| Role | Tag | Purpose |
|------|-----|---------|
| [nfs_mounts](../../ansible/roles/nfs_mounts/README.md) | `nfs` | NAS shares from `nfs_mounts_entries` |
| [whipper](../../ansible/roles/whipper/README.md) | `whipper` | Audio CD ripping (depends on `optical_drive`) |
| [makemkv](../../ansible/roles/makemkv/README.md) | `makemkv` | DVD / Blu-ray ripping (depends on `optical_drive`) |

## monitoring.yml

Applies role `healthchecks` (see [Roles](roles.md#healthchecks)). Requires
`healthchecks_api_key`. API calls run on the controller.

## lynis.yml

| Task | Effect |
|------|--------|
| Install lynis | `pacman -S lynis` |
| Run lynis audit | `lynis audit system --quick --no-colors --cronjob` |
| Read hardening index | From `/var/log/lynis-report.dat` |
| Save report locally | `reports/<host>-lynis-<timestamp>.dat` on the controller |
| Report hardening index | Printed |

## migrate-legacy-docker.yml

Backs up a Debian + Docker host before re-imaging. Writes to
`backups/<host>/` on the controller (git-ignored, mode `0600`).

| Output | Contents |
|--------|----------|
| `docker-containers.json` | `docker inspect` of every container |
| `docker-volumes.txt` | `docker volume ls` |
| `compose-files.tgz` | Compose files under `/root`, `/opt`, `/srv`, `/home` |
| `extra-paths.tgz` | `migrate_extra_paths` (play variable) |
| `home-<user>.tgz` | Home directory of `backup_user` (default `ansible_user`) |
| `mount-<container>-<n>.tgz` | Each mount of containers matching `minecraft_pattern` |

## See Also

- [Inventory](inventory.md)
- [Roles](roles.md)
- [Your First Pi](../tutorials/first-pi.md)
