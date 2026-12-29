# Roles

Ansible roles in `ansible/roles/`. Roles with their own README are linked;
the others are described here.

## Overview

| Role | Purpose | Documentation |
|------|---------|---------------|
| `cis_l1` | CIS Level 1 style hardening | [below](#cis_l1) |
| `healthchecks` | Healthchecks.io checks and pings | [below](#healthchecks) |
| `makemkv` | MakeMKV from a pinned AUR commit | [README](../../ansible/roles/makemkv/README.md) |
| `minecraft` | Minecraft Java server on rootless Podman | [README](../../ansible/roles/minecraft/README.md) |
| `nfs_mounts` | NFS mounts that never block boot | [README](../../ansible/roles/nfs_mounts/README.md) |
| `ntfy` | ntfy push notifications for user units | [below](#ntfy) |
| `optical_drive` | Optical drive access | [below](#optical_drive) |
| `podman` | Rootless Podman with Docker compatibility | [README](../../ansible/roles/podman/README.md) |
| `whipper` | Audio CD ripping with whipper | [README](../../ansible/roles/whipper/README.md) |

## cis_l1

Applied by `harden.yml`. Task areas and tags: see [Playbooks](playbooks.md#hardenyml).

| Variable | Default | Description |
|----------|---------|-------------|
| `cis_l1_disabled_modules` | `cramfs freevxfs hfs hfsplus jffs2 usb-storage` | Kernel modules blocked from loading |
| `cis_l1_ignore_ipv6_ra` | `false` | Ignore IPv6 router advertisements |
| `cis_l1_firewall_tcp_ports` | `[22]` | Inbound TCP ports allowed |
| `cis_l1_firewall_allow_mdns` | `false` | Allow mDNS (UDP 5353 to `224.0.0.251`, `ff02::fb`) |
| `cis_l1_ssh_allowed_sources` | `[]` | Source CIDRs allowed to reach the TCP ports (empty: any) |
| `cis_l1_ssh_allow_users` | `[ansible_user]` | sshd `AllowUsers` |
| `cis_l1_ssh_client_alive_interval` | `300` | sshd `ClientAliveInterval` |
| `cis_l1_ssh_client_alive_count_max` | `3` | sshd `ClientAliveCountMax` |
| `cis_l1_ssh_disable_forwarding` | `true` | sshd `DisableForwarding` |
| `cis_l1_faillock_deny` | `5` | Failed logins before lockout |
| `cis_l1_faillock_unlock_time` | `900` | Lockout duration, seconds |
| `cis_l1_pass_max_days` | `365` | `PASS_MAX_DAYS` |
| `cis_l1_pass_min_days` | `1` | `PASS_MIN_DAYS` |
| `cis_l1_pass_warn_age` | `7` | `PASS_WARN_AGE` |
| `cis_l1_age_existing_users` | `false` | Apply ageing to `root` and `ansible_user` |
| `cis_l1_shell_timeout` | `900` | `TMOUT`, seconds |
| `cis_l1_umask` | `"027"` | Default umask |
| `cis_l1_sudo_timestamp_timeout` | `15` | sudo re-prompt, minutes |
| `cis_l1_journal_max_use` | `200M` | journald `SystemMaxUse` |
| `cis_l1_disabled_services` | avahi, cups, rpcbind, nfs-server, smb, vsftpd, telnet, dnsmasq, snmpd | Stopped and disabled if installed |
| `cis_l1_banner` | Authorised-use notice | `/etc/issue`, `/etc/issue.net`, `/etc/motd` |

## healthchecks

Applied by `monitoring.yml`. Creates or updates checks named
`<healthchecks_prefix> <slug>` through the Healthchecks.io API (on the
controller) and stores each ping URL in `~/.config/healthchecks/<slug>.url`
(`0600`) on the host.

| Variable | Default | Description |
|----------|---------|-------------|
| `healthchecks_user` | `ansible_user` | User owning the ping URLs and units |
| `healthchecks_api_url` | `https://healthchecks.io/api/v3` | Management API |
| `healthchecks_api_key` | `""` | Project API key (read-write). Required |
| `healthchecks_prefix` | `pi_hostname` or inventory name | Check-name prefix |
| `healthchecks_channels` | `"*"` | Integrations alerted |
| `healthchecks_heartbeat_enabled` | `true` | Create check `heartbeat` and timer `hc-heartbeat.timer` |
| `healthchecks_heartbeat_interval` | `5min` | Timer interval |
| `healthchecks_heartbeat_timeout` | `300` | Check period, seconds |
| `healthchecks_heartbeat_grace` | `600` | Check grace, seconds |
| `healthchecks_heartbeat_check` | `""` | Shell command; non-zero sends `/fail` |
| `healthchecks_checks` | `[]` | Extra checks: `{slug, timeout, grace, desc}` |

Installed on the host: `~/.local/bin/hc-ping <slug> [start|fail|<exit-code>]`
(standard input becomes the ping body; never fails the caller) and
`~/.local/bin/hc-heartbeat`.

## ntfy

| Variable | Default | Description |
|----------|---------|-------------|
| `ntfy_user` | `ansible_user` | User whose units can notify |
| `ntfy_server` | `https://ntfy.sh` | ntfy server |
| `ntfy_topic` | `""` | Topic; grants read and post. Required |
| `ntfy_send_test` | `false` | Send a test message during the run |

Installed on the host:

| Item | Description |
|------|-------------|
| `~/.config/ntfy/env` | `NTFY_SERVER`, `NTFY_TOPIC` (`0600`) |
| `~/.local/bin/ntfy-send "<title>"` | Message from standard input; `PRIORITY`, `TAGS` from the environment |
| `ntfy-failure@.service` | User template unit; use with `OnFailure=ntfy-failure@%n.service` |

## optical_drive

Dependency of `whipper` and `makemkv`.

| Variable | Default | Description |
|----------|---------|-------------|
| `optical_drive_user` | `ansible_user` | User added to group `optical` |

Fails if `usb-storage` is blocked in `/etc/modprobe.d`; loads `sg` now and at
boot (`/etc/modules-load.d/sg.conf`).

## See Also

- [Playbooks](playbooks.md)
- [Inventory](inventory.md)
