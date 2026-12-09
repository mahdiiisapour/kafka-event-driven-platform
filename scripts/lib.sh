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

