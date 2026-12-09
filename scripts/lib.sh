#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${PROJECT_ROOT}/work"
KUBECONFIG_PATH="${KUBECONFIG:-${WORK_DIR}/kubeconfig}"

mkdir -p "${WORK_DIR}"
chmod 700 "${WORK_DIR}"

log() { printf '[kafka-sre-lab] %s\n' "$*"; }
die() { printf '[kafka-sre-lab] ERROR: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "Missing required tool: $1"; }
need_kubeconfig() { [[ -s "${KUBECONFIG_PATH}" ]] || die "Missing kubeconfig. Run make kubeconfig after Terraform apply."; }

load_hcloud_token() {
  set +x
  if [[ -z "${HCLOUD_TOKEN:-}" ]]; then
    [[ -r "${PROJECT_ROOT}/.env" ]] || die "Set HCLOUD_TOKEN in the repository's .env file."
    HCLOUD_TOKEN="$(awk '
      /^[[:space:]]*(export[[:blank:]]+)?HCLOUD_TOKEN[[:blank:]]*=/ {
        sub(/^[^=]*=[[:blank:]]*/, "")
        sub(/[[:space:]]+#.*/, "")
        sub(/[[:space:]]+$/, "")
        if ($0 ~ /^"[A-Za-z0-9]+"$/ || $0 ~ /^\047[A-Za-z0-9]+\047$/) {
          $0 = substr($0, 2, length($0) - 2)
        }
        token = $0
      }
      END { if (token ~ /^[A-Za-z0-9]+$/) print token }
    ' "${PROJECT_ROOT}/.env")"
  fi
  [[ "${#HCLOUD_TOKEN}" -gt 20 ]] || die "Set a valid HCLOUD_TOKEN in the repository's .env file."
  export HCLOUD_TOKEN
}
