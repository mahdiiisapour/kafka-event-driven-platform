#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need_kubeconfig
need envsubst

template="${1:-}"
[[ -f "${template}" ]] || die "Usage: scripts/deploy-app.sh <template.yaml>"
: "${APP_NAME:?Set APP_NAME}"
: "${IMAGE:?Set IMAGE to an immutable tag or digest}"
export REPLICAS="${REPLICAS:-1}" APP_SECRET="${APP_SECRET:-optional-app-secret}"
envsubst < "${template}" | kubectl --kubeconfig="${KUBECONFIG_PATH}" apply -f -
kubectl --kubeconfig="${KUBECONFIG_PATH}" -n learning-apps rollout status "deployment/${APP_NAME}" --timeout=5m

