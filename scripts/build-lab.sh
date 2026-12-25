#!/usr/bin/env bash
# Builds the lab end to end: VMs, static DC address, then domain and test users.
# Extra arguments go to site.yml, e.g. --skip-tags test-users
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ANSIBLE_CONFIG="$ROOT/ansible/ansible.cfg"
: "${PROXMOX_VE_API_TOKEN:?Set PROXMOX_VE_API_TOKEN before running this script}"

cd "$ROOT"
terraform apply

read -rs -p "Ansible vault password: " VAULT_PW
echo
VAULT_FILE="$(mktemp)"
trap 'rm -f "$VAULT_FILE"' EXIT
printf '%s' "$VAULT_PW" > "$VAULT_FILE"
unset VAULT_PW

cd "$ROOT/ansible"
ansible-playbook playbooks/dc_static_ip.yml --vault-password-file "$VAULT_FILE"

cd "$ROOT"
terraform apply -auto-approve

cd "$ROOT/ansible"
ansible-playbook site.yml --vault-password-file "$VAULT_FILE" "$@"
