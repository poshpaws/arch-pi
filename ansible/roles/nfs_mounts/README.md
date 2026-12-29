# nfs_mounts

NFS mounts that never block or fail boot. Entries go in `/etc/fstab` with
systemd automount: boot only arms an automount point; the real mount happens
on first access, and an unreachable server is never a boot failure.

## Variables

| Variable | Default | Description |
|---|---|---|
| `nfs_mounts_entries` | `[]` | List of `{src, path, opts?}`; `opts` is appended to the base options |
| `nfs_mounts_base_opts` | see below | Options applied to every entry |

Base options: `defaults,nfsvers=4,_netdev,nofail,x-systemd.automount,x-systemd.mount-timeout=15s,x-systemd.idle-timeout=10min`

| Option | Why |
|---|---|
| `x-systemd.automount` | Boot never waits for the server; mounts on first access |
| `nofail` | A failed mount is not a boot failure |
| `_netdev` | Ordered after the network |
| `x-systemd.mount-timeout=15s` | Give up after 15 s, not systemd's 90 s |
| `x-systemd.idle-timeout=10min` | Unmount when idle; recovers cleanly after a NAS reboot |
| `nfsvers=4` | No rpcbind/statd needed (`cis_l1` disables rpcbind) |

## Example

```yaml
nfs_mounts_entries:
  - src: nas.example.lan:/export/music
    path: /music
```

## Behaviour

- Writes fstab with `state: present` (never mounts during the play, so a down
  server cannot fail it), reloads systemd, starts the `.automount` units.
- Tests each path with a 20 s timeout and reports reachable / not reachable
  without failing.
- While the server is down, accessing the path waits up to the mount timeout
  and then errors; nothing else is affected.
