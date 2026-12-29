# podman

Rootless Podman for one user, compatible with Docker tooling:

- `docker` CLI → podman (`podman-docker`)
- Docker Engine API on `/run/user/<uid>/podman/podman.sock`, with `DOCKER_HOST`
  set at login (works with Docker SDKs, Portainer-style tools, VS Code)
- `docker compose` / `docker-compose` (Compose v2) against that socket
- Short image names resolve from Docker Hub, as with Docker

## What it does

1. Installs `podman`, `podman-docker`, `docker-compose`, `crun`, `netavark`,
   `aardvark-dns`, `passt`.
2. Silences the "Emulate Docker CLI" notice (`/etc/containers/nodocker`).
3. Adds `unqualified-search-registries` drop-in.
4. Adds subordinate UID/GID ranges only if the user has none (never rewrites).
5. Enables lingering so the user's socket and containers survive logout.
6. Enables the user `podman.socket` and `podman-auto-update.timer`.
7. Sets `DOCKER_HOST` in `/etc/profile.d/podman-docker-host.sh`.
8. Verifies: rootless, cgroups v2 with memory controller, crun, netavark,
   Docker API `_ping` = `OK`, `docker version`, `docker compose version`,
   and `docker run --rm hello-world`.

## Variables

| Variable | Default | Description |
|---|---|---|
| `podman_user` | `ansible_user` or `archuser` | Rootless container user |
| `podman_packages` | see defaults | Packages installed |
| `podman_unqualified_search_registries` | `[docker.io]` | Registries for short names |
| `podman_subid_start` / `podman_subid_count` | `165536` / `65536` | Used only when the user has no range |
| `podman_rootful_socket` | `false` | Also run root API socket (`/run/podman/podman.sock`) |
| `podman_auto_update` | `true` | Daily update of `io.containers.autoupdate=registry` containers |
| `podman_smoke_test` | `true` | Run `hello-world` via the docker CLI |

## Interaction with cis_l1

- **Firewall**: published ports are blocked by the default-deny nftables input
  chain. Add them to `cis_l1_firewall_tcp_ports` in `group_vars/pis.yml` and
  run `harden.yml --tags firewall`.
- **IP forwarding**: CIS sets `net.ipv4.ip_forward=0`. Rootless networking
  (pasta) does not need it. Rootful bridge networks do, which is one reason
  `podman_rootful_socket` is off.
- **Privileged ports**: rootless containers cannot bind host ports below 1024;
  publish on e.g. 8080 instead.
