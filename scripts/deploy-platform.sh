#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
cd "${PROJECT_ROOT}"
[[ -n "${HCLOUD_TOKEN:-}" ]] || die "HCLOUD_TOKEN is required."
[[ -s "${PROJECT_ROOT}/ansible/inventory/hosts.yml" ]] || "${PROJECT_ROOT}/scripts/generate-inventory.sh"
ANSIBLE_CONFIG="${PROJECT_ROOT}/ansible/ansible.cfg" ANSIBLE_LOCAL_TEMP="${WORK_DIR}/ansible-local" ANSIBLE_COLLECTIONS_PATH="${WORK_DIR}/collections" ansible-playbook -i "${PROJECT_ROOT}/ansible/inventory/hosts.yml" "${PROJECT_ROOT}/ansible/playbooks/platform.yml"

