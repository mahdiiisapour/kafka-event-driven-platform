#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
cd "${PROJECT_ROOT}"
need ansible-playbook
need ansible-galaxy
need ssh-keyscan
need ssh-keygen
need ssh
need kubectl
load_hcloud_token

"${PROJECT_ROOT}/scripts/generate-inventory.sh"
control_ip="$(jq -er '.public_ipv4' "${WORK_DIR}/ssh-endpoint.json")"
control_alias="$(jq -er '.ssh_host_key_alias' "${WORK_DIR}/ssh-endpoint.json")"
known_hosts="${WORK_DIR}/known_hosts"
if ! ssh-keygen -F "${control_alias}" -f "${known_hosts}" >/dev/null 2>&1; then
  for attempt in {1..15}; do
    if host_keys="$(ssh-keyscan -T 5 -t ed25519 "${control_ip}" 2>/dev/null)" && [[ -n "${host_keys}" ]]; then
      break
    fi
    [[ "${attempt}" -lt 15 ]] || die "Could not scan the control-plane SSH host key."
    sleep 2
  done
  printf '%s\n' "${host_keys}" | ssh-keygen -lf -
  if [[ "${ACCEPT_SSH_HOST_KEYS:-no}" != yes ]]; then
    read -r -p "Compare these fingerprints with the control-plane console. Accept them? [y/N] " answer
    [[ "${answer}" =~ ^[Yy]$ ]] || die "SSH host keys were not accepted."
  else
    log "Pinning the control-plane SSH host key on first use."
  fi
  printf '%s\n' "${host_keys}" | awk -v alias="${control_alias}" '{print alias, $2, $3}' >> "${known_hosts}"
fi
while IFS=$'\t' read -r worker_ip worker_alias; do
  if ! ssh-keygen -F "${worker_alias}" -f "${known_hosts}" >/dev/null 2>&1; then
    for attempt in {1..15}; do
      if host_keys="$(ssh -n -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=${known_hosts}" \
        -o "HostKeyAlias=${control_alias}" "root@${control_ip}" ssh-keyscan -T 5 -t ed25519 "${worker_ip}")" && [[ -n "${host_keys}" ]]; then
        break
      fi
      [[ "${attempt}" -lt 15 ]] || die "Worker ${worker_ip}:22 is unreachable from the control plane. Check its private interface and DHCP lease."
      sleep 2
    done
    printf '%s\n' "${host_keys}" | awk -v alias="${worker_alias}" '{print alias, $2, $3}' >> "${known_hosts}"
  fi
done < <(jq -r '.all.children.workers.hosts[] | [.ansible_host, .ssh_host_key_alias] | @tsv' "${PROJECT_ROOT}/ansible/inventory/hosts.yml")

mkdir -p "${WORK_DIR}/ansible-local"
mkdir -p "${WORK_DIR}/collections" "${WORK_DIR}/galaxy-cache"
ANSIBLE_CONFIG="${PROJECT_ROOT}/ansible/ansible.cfg" ANSIBLE_LOCAL_TEMP="${WORK_DIR}/ansible-local" ANSIBLE_GALAXY_CACHE_DIR="${WORK_DIR}/galaxy-cache" ansible-galaxy collection install -p "${WORK_DIR}/collections" -r "${PROJECT_ROOT}/ansible/requirements.yml"
ANSIBLE_CONFIG="${PROJECT_ROOT}/ansible/ansible.cfg" ANSIBLE_LOCAL_TEMP="${WORK_DIR}/ansible-local" ANSIBLE_COLLECTIONS_PATH="${WORK_DIR}/collections" ansible-playbook -i "${PROJECT_ROOT}/ansible/inventory/hosts.yml" "${PROJECT_ROOT}/ansible/playbooks/site.yml"
"${PROJECT_ROOT}/scripts/get-kubeconfig.sh"
export KUBECONFIG="${WORK_DIR}/kubeconfig"
for attempt in {1..15}; do
  if kubectl --request-timeout=3s get --raw=/readyz >/dev/null 2>&1; then
    break
  fi
  [[ "${attempt}" -lt 15 ]] || die "Kubernetes API did not become reachable at ${control_ip}:6443."
  sleep 1
done
bash "${PROJECT_ROOT}/scripts/tunnel.sh" &
tunnel_pid=$!
trap 'kill "${tunnel_pid}" 2>/dev/null || true; wait "${tunnel_pid}" 2>/dev/null || true' EXIT
"${PROJECT_ROOT}/scripts/smoke-test.sh"
"${PROJECT_ROOT}/scripts/verify.sh"

