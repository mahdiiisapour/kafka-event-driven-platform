#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
cd "${PROJECT_ROOT}"
need ansible-playbook
need ansible-galaxy
need ssh-keyscan
[[ -n "${HCLOUD_TOKEN:-}" ]] || die "HCLOUD_TOKEN is required by CCM and CSI installation."

"${PROJECT_ROOT}/scripts/generate-inventory.sh"
hosts=()
while IFS= read -r host; do
  hosts+=("${host}")
done < <(jq -r '.all.children.control_plane.hosts[], .all.children.workers.hosts[] | .ansible_host' "${PROJECT_ROOT}/ansible/inventory/hosts.yml")
: > "${WORK_DIR}/known_hosts.pending"
for host in "${hosts[@]}"; do
  ssh-keyscan -T 10 -H "${host}" >> "${WORK_DIR}/known_hosts.pending" 2>/dev/null || die "Could not scan SSH host key for ${host}"
done
ssh-keygen -lf "${WORK_DIR}/known_hosts.pending"
if [[ "${ACCEPT_SSH_HOST_KEYS:-no}" != yes ]]; then
  read -r -p "Compare these fingerprints with the Hetzner console. Accept them? [y/N] " answer
  [[ "${answer}" =~ ^[Yy]$ ]] || die "SSH host keys were not accepted."
fi
mv "${WORK_DIR}/known_hosts.pending" "${WORK_DIR}/known_hosts"
chmod 600 "${WORK_DIR}/known_hosts"

mkdir -p "${WORK_DIR}/ansible-local"
mkdir -p "${WORK_DIR}/collections" "${WORK_DIR}/galaxy-cache"
ANSIBLE_CONFIG="${PROJECT_ROOT}/ansible/ansible.cfg" ANSIBLE_LOCAL_TEMP="${WORK_DIR}/ansible-local" ANSIBLE_GALAXY_CACHE_DIR="${WORK_DIR}/galaxy-cache" ansible-galaxy collection install -p "${WORK_DIR}/collections" -r "${PROJECT_ROOT}/ansible/requirements.yml"
ANSIBLE_CONFIG="${PROJECT_ROOT}/ansible/ansible.cfg" ANSIBLE_LOCAL_TEMP="${WORK_DIR}/ansible-local" ANSIBLE_COLLECTIONS_PATH="${WORK_DIR}/collections" ansible-playbook -i "${PROJECT_ROOT}/ansible/inventory/hosts.yml" "${PROJECT_ROOT}/ansible/playbooks/site.yml"
"${PROJECT_ROOT}/scripts/get-kubeconfig.sh"
"${PROJECT_ROOT}/scripts/smoke-test.sh"
"${PROJECT_ROOT}/scripts/verify.sh"

