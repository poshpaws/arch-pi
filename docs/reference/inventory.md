# Inventory

Groups, files and where variables are defined.

## Overview

`ansible/ansible.cfg` sets `inventory = inventories/local/hosts.ini`.
`inventories/local/` is git-ignored site configuration; `inventories/example/`
is the committed template.

## Groups

| Group | Members | Used by |
|-------|---------|---------|
| `pis` | Children: `media`, `containers`, `minecraft` | `site.yml`, `harden.yml`, `lynis.yml`, `monitoring.yml` |
| `media` | Hosts | `media.yml` |
| `containers` | Hosts | `podman.yml` (play 1) |
| `minecraft` | Hosts | `podman.yml` (play 2) |
| `legacy` | Hosts not yet on the Arch image | `migrate-legacy-docker.yml` only |

A host in `legacy` must not also be in `pis`: the Arch roles use `pacman`.

## Host Variables in `hosts.ini`

| Variable | Description |
|----------|-------------|
| `ansible_host` | IP address or DNS name |
| `pi_hostname` | Hostname set by `site.yml`; also the Healthchecks check-name prefix. Default: inventory name |

## Files

| Path | Committed | Contents |
|------|-----------|----------|
| `ansible/group_vars/all/ntfy.yml` | Yes | `ntfy_server`, `ntfy_topic` (from `vault_ntfy_topic`) |
| `ansible/group_vars/all/healthchecks.yml` | Yes | `healthchecks_api_key` (from `vault_healthchecks_api_key`) |
| `ansible/group_vars/pis.yml` | Yes | `cis_l1_firewall_allow_mdns: true` |
| `ansible/group_vars/media.yml` | Yes | `cis_l1_disabled_modules` without `usb-storage` |
| `inventories/<name>/hosts.ini` | Example only | Hosts and groups |
| `inventories/<name>/group_vars/all/site.yml` | Example only | `ansible_user` |
| `inventories/<name>/group_vars/all/become.yml` | No | `ansible_become_password` (from `vault_become_password`) |
| `inventories/<name>/group_vars/all/vault*.yml` | No | Vault-encrypted secrets |
| `inventories/<name>/group_vars/media.yml` | Example only | `nfs_mounts_entries` |
| `inventories/<name>/host_vars/<host>/main.yml` | Example only | Per-host settings |
| `inventories/<name>/host_vars/<host>/vault.yml` | No | Per-host `vault_become_password` |

Variables in `ansible/group_vars/` (next to the playbooks) take precedence
over the same variables in `inventories/<name>/group_vars/`.

## Vault Variables

| Variable | Set with | Used by |
|----------|----------|---------|
| `vault_become_password` | `./set-become-password.sh [host]` | `ansible_become_password` |
| `vault_ntfy_topic` | `./set-vault-secret.sh vault_ntfy_topic` | `ntfy` role |
| `vault_healthchecks_api_key` | `./set-vault-secret.sh vault_healthchecks_api_key` | `healthchecks` role |

The vault password comes from `vault-pass.sh`: macOS Keychain or Linux
libsecret item `ansible-vault-arch`. With no item and no encrypted files in
`inventories/`, it prints a placeholder so plain runs work.

## See Also

- [Playbooks](playbooks.md)
- [How to set up the vault password](../how-to/set-up-vault-password.md)
