#!/bin/bash
# Store a secret in Ansible Vault as inventories/local/group_vars/all/<var>.yml (one file per
# secret, so it can be replaced). Run in a real terminal: input is hidden.
#
#   ./set-vault-secret.sh vault_healthchecks_api_key
set -euo pipefail
cd "$(dirname "$0")"

# Never encrypt with the fresh-clone placeholder: require the real vault password.
export VAULT_PASS_REQUIRE=1
./vault-pass.sh >/dev/null || exit 1
var="${1:?usage: $0 <vault_variable_name>}"
[[ "$var" =~ ^vault_[a-z0-9_]+$ ]] || { echo "Name must look like vault_something." >&2; exit 1; }
[[ -t 0 ]] || { echo "Needs an interactive terminal." >&2; exit 1; }
read -rsp "Value for $var: " v1; echo
read -rsp "Repeat: " v2; echo
[[ -n "$v1" && "$v1" == "$v2" ]] || { echo "Empty or mismatched." >&2; exit 1; }
out="inventories/local/group_vars/all/${var}.yml"
mkdir -p inventories/local/group_vars/all
tmp="$(mktemp inventories/local/group_vars/all/.vault.XXXXXX)"; trap 'rm -f "$tmp"' EXIT
{ echo "---"; printf '%s' "$v1" | ansible-vault encrypt_string --stdin-name "$var" 2>/dev/null; } > "$tmp"
unset v1 v2
chmod 600 "$tmp"; mv "$tmp" "$out"; trap - EXIT
echo "Wrote $out"
