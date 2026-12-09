#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need kubectl
need jq

private_file="${WORK_DIR}/kubeconfig.private"
[[ -s "${private_file}" ]] || die "The private kubeconfig has not been fetched. Run make configure."
private_ip="$(jq -er '.private_ip' "${WORK_DIR}/ssh-endpoint.json")"
public_ip="$(jq -er '.public_ipv4' "${WORK_DIR}/ssh-endpoint.json")"
cluster="$(kubectl --kubeconfig="${private_file}" config view --minify -o jsonpath='{.contexts[0].context.cluster}')"
pending="$(mktemp "${WORK_DIR}/kubeconfig.XXXXXX")"
cp "${private_file}" "${pending}"
kubectl --kubeconfig="${pending}" config set-cluster "${cluster}" \
  --server="https://${public_ip}:6443" --tls-server-name="${private_ip}" >/dev/null
mv "${pending}" "${WORK_DIR}/kubeconfig"
chmod 600 "${WORK_DIR}/kubeconfig" "${private_file}"
log "Kubeconfig written to work/kubeconfig for https://${public_ip}:6443."

