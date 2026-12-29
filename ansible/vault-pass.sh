#!/bin/sh
# Ansible vault password source (ansible.cfg: vault_password_file).
# Looks up the secret "ansible-vault-arch" in:
#   macOS  login Keychain   (security add-generic-password -a "$USER" -s ansible-vault-arch -w)
#   Linux  libsecret        (secret-tool store --label='Ansible Vault' service ansible-vault-arch)
#
# If no secret store entry exists AND the inventory holds no vault-encrypted
# files, prints a placeholder so plain playbook runs work on a fresh clone.
# VAULT_PASS_REQUIRE=1 (set by the set-*.sh helpers) disables the placeholder,
# so nothing is ever encrypted with it.
SERVICE=ansible-vault-arch
DIR="$(cd "$(dirname "$0")" && pwd)"

if [ "$(uname -s)" = Darwin ] && command -v security >/dev/null 2>&1; then
    pw="$(security find-generic-password -a "$USER" -s "$SERVICE" -w 2>/dev/null)" && { printf '%s\n' "$pw"; exit 0; }
elif command -v secret-tool >/dev/null 2>&1; then
    pw="$(secret-tool lookup service "$SERVICE" 2>/dev/null)" && [ -n "$pw" ] && { printf '%s\n' "$pw"; exit 0; }
fi

if [ "${VAULT_PASS_REQUIRE:-0}" != 1 ] && ! grep -rqs '^\$ANSIBLE_VAULT\|!vault' "$DIR/inventories" 2>/dev/null; then
    echo "no-vault-in-use"
    exit 0
fi
echo "vault-pass.sh: no '$SERVICE' secret found. See docs/how-to/set-up-vault-password.md" >&2
exit 1
