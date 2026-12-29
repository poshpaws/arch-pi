#!/bin/bash
# Store the sudo (become) password for the Pis in Ansible Vault.
# Run in a real terminal (not via Claude's "!"), so the prompt can hide input.
#
#   ./set-become-password.sh      -> inventories/local/group_vars/all/vault.yml (every host)
#   ./set-become-password.sh pi2  -> inventories/local/host_vars/pi2/vault.yml (override)
set -euo pipefail
cd "$(dirname "$0")"

# Never encrypt with the fresh-clone placeholder: require the real vault password.
export VAULT_PASS_REQUIRE=1
./vault-pass.sh >/dev/null || exit 1

if [[ $# -gt 0 ]]; then
    out="inventories/local/host_vars/$1/vault.yml"
else
    out="inventories/local/group_vars/all/vault.yml"
fi

[[ -t 0 ]] || { echo "Needs an interactive terminal." >&2; exit 1; }
read -rsp "sudo password: " pw1; echo
read -rsp "Repeat: " pw2; echo
[[ -n "$pw1" && "$pw1" == "$pw2" ]] || { echo "Empty or mismatched." >&2; exit 1; }

mkdir -p "$(dirname "$out")"
tmp="$(mktemp "$(dirname "$out")/.vault.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
# Value goes in on stdin, never on the command line; encrypt_string quotes it
# safely whatever characters it contains.
{
    echo "---"
    echo "# Encrypted with the Keychain-backed vault password (vault-pass.sh)."
    printf '%s' "$pw1" | ansible-vault encrypt_string --stdin-name vault_become_password 2>/dev/null
} > "$tmp"
unset pw1 pw2
chmod 600 "$tmp"
mv "$tmp" "$out"
trap - EXIT
echo "Wrote $out"

# Tell Ansible to use it (site config, git-ignored).
become_vars="inventories/local/group_vars/all/become.yml"
if [[ ! -f "$become_vars" ]]; then
    mkdir -p "$(dirname "$become_vars")"
    printf -- '---\n# sudo password from the vault (set-become-password.sh).\nansible_become_password: "{{ vault_become_password }}"\n' > "$become_vars"
    echo "Wrote $become_vars"
fi
