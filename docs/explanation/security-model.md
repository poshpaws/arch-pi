# Security Model

What is this setup protecting against, and where does each defence sit?

## Background

The Pis are small, always-on Linux machines on a home network, reachable
over SSH, running a game server that friends connect to and services that
talk to the internet. The realistic threats are password guessing, a
vulnerable service being exploited, secrets leaking (including through a
public repository), and the slower failure of nobody noticing something
broke.

## Layers

### Access: keys, not passwords

From the first boot, SSH accepts **keys only**: password and
keyboard-interactive logins are off, `root` can only log in with a key, and
the default `alarm` account is locked and expired. This is set in the image,
not later by Ansible, so there is no window where a fresh Pi accepts
passwords. `harden.yml` then narrows SSH further (`AllowUsers`, modern
ciphers, idle timeouts, no forwarding).

The password chosen at build time still matters: it is what `sudo` asks for.
A stolen SSH key alone gives a shell, not root.

### The host: CIS Level 1, adapted

CIS publishes no benchmark for Arch Linux, so `cis_l1` applies the Level 1
controls of the Ubuntu/Debian benchmark that make sense on a Pi: a
default-deny nftables firewall, kernel network hardening, restricted core
dumps, account lockout and password rules, `sudo` logging, and removal of
services that are not needed.

The result cannot be *certified* as CIS-compliant; there is no benchmark to
certify against. Lynis (`lynis.yml`) measures the effect instead. Some
controls are deliberately relaxed where they would break the Pi's job: USB
storage stays loadable on media hosts because USB disc drives need it, and
mDNS is allowed through the firewall so `<host>.local` works.

### Services: rootless containers

Containers run under an unprivileged user with rootless Podman. A container
escape lands in that user's account, not root's. The root-owned Docker API
socket is off by default for the same reason.

### Supply chain: pinned and verified

The base tarball is the root of trust: it supplies the image's first pacman
keyring. Its download server offers no HTTPS, so the build verifies the
tarball's PGP signature against the Arch Linux ARM Build System key, committed
in `keys/` and pinned by fingerprint, and stops if the check fails. Package
signatures are then verified inside the image build. Each Pi replaces the
build-time pacman signing key with its own on first configuration, so Pis
flashed from the same image do not share one.

Software built from the AUR (MakeMKV) is pinned to a reviewed commit, and the
role refuses to build if the recipe does not match the pinned version. It is
built by a locked system user in a directory the login user cannot write to,
and root installs only a copy it has checked, so compromising the login
account is not enough to get a package installed as root.

### Secrets: encrypted and out of the repository

The `sudo` password, the notification topic and the monitoring API key are
stored with Ansible Vault, unlocked by a random password held in the
operating system's secret store (macOS Keychain or libsecret). The encrypted
files live in `inventories/local/`, which git ignores; the repository holds
only placeholders. API calls that need the monitoring key run on the
controller, so the key never reaches a Pi.

## Trade-offs

| Choice | Cost |
|--------|------|
| Unlocking the vault from the login keychain | Anyone using your unlocked computer session can run playbooks with `sudo` on the Pis |
| One password for `root` and the admin user | Simpler recovery at the console; one secret protects both |
| ntfy.sh for notifications | Anyone who learns the topic can read alerts; the topic is random and kept in the vault |
| Physical access | The Pi has no secure boot; whoever holds the SD card holds the system |

## Implications

- Losing the SSH key means console access (screen and keyboard) to recover.
- Rotating a secret means re-running the vault helper; nothing is stored in
  plain text to clean up.
- Before publishing the repository, check `git status`: everything sensitive
  should appear as ignored.

## Further Reading

- [Architecture](architecture.md)
- [Monitoring](monitoring.md)
- [How to set up the vault password](../how-to/set-up-vault-password.md)
