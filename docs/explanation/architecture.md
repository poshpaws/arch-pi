# Architecture

How does a blank SD card become a monitored, hardened Pi running containers,
and why is the work split the way it is?

![Architecture](../diagrams/architecture.svg)

> Source: [diagrams/architecture.mmd](../diagrams/architecture.mmd) — regenerate with `make diagrams` in `docs/`

## Background

The project grew from one practical need: an Arch Linux ARM image for a
Raspberry Pi 4 that boots ready to manage, without a monitor, keyboard or
first-boot wizard. Everything after that (hardening, containers, game server,
disc ripping, backups) is layered on with Ansible.

## Two Stages: Image, Then Configuration

The work is deliberately split into a **build stage** and a **configuration
stage**.

### The image does the minimum

`build-alarm-img.sh` only does what must be true *before* the first network
login: a user with `sudo`, your SSH key, key-only SSH, the default `alarm`
account disabled, a root filesystem that grows to fill the card, and
`python` so Ansible can work. It also runs a full `pacman -Syu` inside the
image, so a new Pi does not boot with months-old packages.

Anything that could change, differ between Pis, or need re-applying lives in
Ansible instead. An image is a snapshot; a playbook can be run again tomorrow
and converge every Pi to the same state.

### Building on x86_64 with emulation

The image is built on an ordinary x86_64 Arch machine. Rather than
installing ARM packages from the outside (which skips their install scripts
and risks a partial upgrade), the build runs the image's *own* `pacman`
inside an `arch-chroot`, with `qemu-user-static` translating the ARM binaries.
This is slower, but every package installs exactly as it would on the Pi:
signatures checked, hooks run.

### Ansible owns everything after first boot

Playbooks are grouped by purpose and target inventory groups, not
individual hosts:

- `site.yml` and `harden.yml` apply to **every** Pi (`pis`)
- `podman.yml`, `media.yml` and the Minecraft play apply to hosts that opt
  in through their groups

A Pi's role in life is therefore declared in one place, the inventory, and
the same playbooks serve one Pi or ten.

## Containers: Rootless Podman with Docker Compatibility

Services run as containers under **rootless Podman**, driven by systemd
through Quadlet unit files. Docker compatibility (`docker` CLI, the Docker
API socket, Compose) is provided so existing tooling and compose files keep
working.

Rootless matters on a small always-on box: a compromised container gets an
unprivileged user's access, not root's. Quadlet makes each container an
ordinary systemd unit, so it starts at boot, restarts on failure and logs to
the journal like any other service, with no container daemon in the middle.

## Data Lives Off the Pi

SD cards fail. Anything worth keeping, such as the music library, ripped
discs and nightly Minecraft backups, goes to a NAS over NFS. The mounts use
systemd automount, so the Pi never waits for, or fails to boot without, the
NAS.

## Site Configuration Is Separate from the Code

`ansible/` holds generic roles and playbooks with neutral defaults
(`archuser`, example addresses). Everything specific to one installation,
including hosts, addresses, NAS paths and encrypted secrets, lives in
`inventories/local/`, which is never committed. The repository can be shared
publicly while a working installation keeps its own private copy.

## Alternatives Considered

| Alternative | Why not |
|-------------|---------|
| Raspberry Pi OS / Ubuntu | Arch's rolling release and minimal base suit a hand-assembled image; trade-off: no official CIS benchmark (see [Security Model](security-model.md)) |
| Configure everything inside the image | Every change would mean rebuilding and re-flashing; Ansible can re-apply in place |
| Docker Engine | Needs a root daemon; rootless Podman with systemd units gives the same workflow with less privilege |
| Local backups on the SD card | Lost with the card they protect |

## Implications

- Re-imaging a Pi is cheap: flash, run `site.yml`, `harden.yml` and the
  service playbooks, restore data from the NAS.
- Adding a Pi is an inventory change, not new code.
- The image build needs an x86_64 Arch machine and takes tens of minutes,
  mostly emulated package installation.

## Further Reading

- [Security Model](security-model.md)
- [Monitoring](monitoring.md)
- [Playbooks reference](../reference/playbooks.md)
