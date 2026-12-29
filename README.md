# Arch Linux ARM on Raspberry Pi 4, managed with Ansible

Build a minimal, headless Arch Linux ARM image for the Raspberry Pi 4, then
configure the Pis with Ansible: CIS Level 1 style hardening, rootless Podman
with Docker compatibility, a Minecraft server, CD/DVD/Blu-ray ripping, NAS
backups, push notifications and a dead man's switch.

## Quick Start

```bash
git clone https://github.com/poshpaws/arch-pi.git && cd arch-pi
cp ~/.ssh/id_ed25519.pub authorized_keys
sudo ./build-alarm-img.sh 8G pi1.img        # on an x86_64 Arch Linux host
cd ansible
cp -R inventories/example inventories/local  # then edit hosts.ini
ansible-playbook site.yml -K
ansible-playbook harden.yml -K
```

The full walkthrough is [Your First Pi](docs/tutorials/first-pi.md).

## Layout

| Path | Contents |
|------|----------|
| `build-alarm-img.sh` | SD card image builder |
| `ansible/*.yml` | Playbooks |
| `ansible/roles/` | Roles |
| `ansible/inventories/example/` | Template inventory (copy to `inventories/local/`, which is git-ignored) |
| `docs/` | Documentation ([Diataxis](https://diataxis.fr/)) |

## Documentation

- [Tutorial: Your First Pi](docs/tutorials/first-pi.md)
- [How to set up the vault password](docs/how-to/set-up-vault-password.md)
- [Reference](docs/reference/): playbooks, inventory, roles, image build
- [Architecture](docs/explanation/architecture.md), [Security Model](docs/explanation/security-model.md), [Monitoring](docs/explanation/monitoring.md)

Diagrams are generated from source: `make -C docs diagrams` (needs
[`seb`](https://crates.io/crates/seb)).

## Credits

The Diataxis section guidelines in `docs/*/README.md` follow templates from
`pfeff/claude-skills` (MIT licence).
