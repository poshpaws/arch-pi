# minecraft

Minecraft Java server ([itzg/minecraft-server](https://docker-minecraft-server.readthedocs.io),
arm64) on **rootless podman**, run by systemd through a **Quadlet** unit, so it
starts at boot (via the podman role's linger) and restarts on failure.

Depends on the `podman` role.

## What it does

1. Refuses to run until `minecraft_eula_accepted: true`.
2. Creates `~/minecraft/data` (world, owned by the user) and config dirs.
3. Optionally restores a world archive into an **empty** data dir, then
   checks `<level>/level.dat` landed in the right place.
4. Writes `~/.config/minecraft/server.env` (0600) and
   `~/.config/containers/systemd/minecraft.container`.
5. Starts `minecraft.service` (user scope) and waits for the port.

`UserNS=keep-id:uid=1000,gid=1000` maps the host user to the image's uid 1000,
so world files on the host are owned by the user and backups need no root.

## Variables

| Variable | Default | Description |
|---|---|---|
| `minecraft_eula_accepted` | `false` | Must be `true` (https://aka.ms/MinecraftEULA) |
| `minecraft_image` | `docker.io/itzg/minecraft-server:java17` | Java 17 suits 1.17–1.20.4 |
| `minecraft_version` | `"1.19"` | Server version; world upgrades are one-way |
| `minecraft_type` | `VANILLA` | `PAPER`, `FABRIC`, … per itzg docs |
| `minecraft_level_name` | `world` | World folder name |
| `minecraft_mode` / `minecraft_difficulty` | `survival` / `easy` | Game settings |
| `minecraft_memory` | `3G` | JVM heap |
| `minecraft_port` | `25565` | Host TCP port (open it in `cis_l1_firewall_tcp_ports`) |
| `minecraft_ops` / `minecraft_whitelist` | `[]` | Player names |
| `minecraft_restore_archive` | `""` | Controller path to a data-dir `.tgz` |
| `minecraft_restore_strip_components` | `0` | Leading path parts to strip on restore |
| `minecraft_auto_update` | `true` | `AutoUpdate=registry` for podman-auto-update |
| `minecraft_lan_announce` | `true` | Advertise in clients' LAN game scan (UDP 224.0.2.60:4445) |
| `minecraft_lan_announce_name` | `minecraft_motd` | Name shown in the LAN list |
| `minecraft_backup_enabled` | `false` | Nightly backup to NAS |
| `minecraft_backup_nfs_src` | `""` | NFS export, e.g. `nas.example.lan:/export/backups` |
| `minecraft_backup_mount` | `/mnt/backup` | Automount point (via `nfs_mounts` role) |
| `minecraft_backup_subdir` | `<hostname>/minecraft` | Folder on the share |
| `minecraft_backup_keep` | `14` | Archives kept |
| `minecraft_backup_schedule` | `*-*-* 04:00:00` | systemd `OnCalendar` |

## Backups

`minecraft-backup.timer` (user unit) runs `~/.local/bin/minecraft-backup`:
`save-off` + `save-all flush`, tar.gz written as `.part`, `gzip -t`, renamed,
`save-on` (always, via trap), then prune to `minecraft_backup_keep`. Archives
contain `data/...`, so restore with `minecraft_restore_strip_components: 1`.

```bash
systemctl --user start minecraft-backup      # back up now
systemctl --user list-timers minecraft-backup.timer
journalctl --user -u minecraft-backup
```

## Operating

```bash
systemctl --user status minecraft
journalctl --user -u minecraft -f
podman exec -i minecraft rcon-cli          # server console
podman exec minecraft rcon-cli save-all    # flush world before a backup
```
