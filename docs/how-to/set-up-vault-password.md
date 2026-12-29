# How to Set Up the Vault Password

Store secrets (the Pis' `sudo` password, notification tokens, API keys) in
Ansible Vault, unlocked from your operating system's secret store, so
playbooks run without `-K` or password prompts.

## Prerequisites

- A working inventory in `ansible/inventories/local/` (see
  [Your First Pi](../tutorials/first-pi.md))
- macOS, or Linux with a desktop session that runs a Secret Service provider
  (GNOME Keyring, KDE Wallet or KeePassXC)
- A terminal you can type into: the helper scripts hide what you type

Run every command from the `ansible/` directory.

## Steps

### 1. Create the vault password in your secret store

The vault password is random and never typed by hand. It is stored under the
name `ansible-vault-arch`, which `vault-pass.sh` looks up.

**macOS** (login Keychain):

```bash
security add-generic-password -a "$USER" -s ansible-vault-arch \
  -l "Ansible Vault" -w "$(openssl rand -base64 32)"
```

**Linux** (libsecret):

```bash
sudo pacman -S --needed libsecret
openssl rand -base64 32 | secret-tool store --label="Ansible Vault" service ansible-vault-arch
```

### 2. Check Ansible can read it

```bash
./vault-pass.sh | wc -c
```

The result is `45` (44 characters and a newline). If you see
`no-vault-in-use` instead, step 1 did not store the secret.

### 3. Store the sudo password

```bash
./set-become-password.sh
```

Type the password you chose when building the image, twice:

```
sudo password:
Repeat:
Wrote inventories/local/group_vars/all/vault.yml
Wrote inventories/local/group_vars/all/become.yml
```

`vault.yml` holds the encrypted password; `become.yml` tells Ansible to use it.

If one Pi has a different `sudo` password, store it for that host only:

```bash
./set-become-password.sh pi2
```

### 4. Store any other secrets

Each secret goes in its own encrypted file:

```bash
./set-vault-secret.sh vault_ntfy_topic
./set-vault-secret.sh vault_healthchecks_api_key
```

| Secret | Used by | Value |
|--------|---------|-------|
| `vault_ntfy_topic` | `ntfy` role | A random topic name; generate one with `openssl rand -hex 16` |
| `vault_healthchecks_api_key` | `healthchecks` role (`monitoring.yml`) | A Healthchecks.io project API key (read-write) |

To import a secret straight from 1Password without it appearing on screen:

```bash
{ echo "---"; op read "op://Private/healthchecks.io/credential" | tr -d '\n' \
    | VAULT_PASS_REQUIRE=1 ansible-vault encrypt_string --stdin-name vault_healthchecks_api_key; } \
  > inventories/local/group_vars/all/vault_healthchecks_api_key.yml
chmod 600 inventories/local/group_vars/all/vault_healthchecks_api_key.yml
```

Replace the `op://` reference with your item's. `VAULT_PASS_REQUIRE=1` makes
sure the real vault password is used.

### 5. Run playbooks without `-K`

```bash
ansible-playbook site.yml
```

## Verification

Run a command with `sudo` on every Pi. It succeeds without a prompt:

```bash
ansible pis -b -m command -a whoami
```

```
pi1 | CHANGED | rc=0 >>
root
```

## Troubleshooting

### `vault-pass.sh: no 'ansible-vault-arch' secret found`

Your inventory contains encrypted files, but the secret store has no entry.
Do step 1. If you are on a new computer, create the entry with the **same**
value as before; a new random value cannot decrypt existing files.

### `Decryption failed (no vault secrets were found that could decrypt)`

The vault password changed after the files were encrypted. Run step 3 and
step 4 again to re-encrypt every secret with the current password.

### `Missing sudo password`

`become.yml` is missing. Run step 3; it creates the file if it does not exist.

### `Cannot autolaunch D-Bus without X11 $DISPLAY` (Linux)

`secret-tool` needs a desktop session with a Secret Service provider. Run the
helpers from a desktop terminal, or point Ansible at your own password script:

```bash
export ANSIBLE_VAULT_PASSWORD_FILE=/path/to/your-script
```

### macOS asks for Keychain access on every run

Open **Keychain Access**, find `ansible-vault-arch`, select **Access Control**
and add `/usr/bin/security` to the allowed applications. To be asked every
time instead, remove it.

### `Needs an interactive terminal`

The helper scripts read the secret with hidden input. Run them in a terminal
window, not through a tool that captures output.

## See Also

- [Your First Pi](../tutorials/first-pi.md)
- [Documentation index](../README.md)
