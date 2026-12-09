#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need terraform

private_file="${WORK_DIR}/kubeconfig.private"
[[ -s "${private_file}" ]] || die "The private kubeconfig has not been fetched. Run make configure."
private_ip="$(terraform -chdir="${PROJECT_ROOT}/terraform" output -json control_plane | jq -r '.private_ip')"
public_ip="$(terraform -chdir="${PROJECT_ROOT}/terraform" output -json control_plane | jq -r '.public_ipv4')"
sed "s#https://${private_ip}:6443#https://${public_ip}:6443#" "${private_file}" > "${WORK_DIR}/kubeconfig"
chmod 600 "${WORK_DIR}/kubeconfig" "${private_file}"
log "Kubeconfig written to work/kubeconfig. Export KUBECONFIG=${WORK_DIR}/kubeconfig"

