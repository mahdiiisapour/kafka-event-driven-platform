#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

failed=0
for tool in terraform ansible-playbook python3 kubectl helm git ssh jq yq make; do
  if command -v "${tool}" >/dev/null 2>&1; then
    printf '%-20s %s\n' "${tool}" "$(command -v "${tool}")"
  else
    printf '%-20s MISSING\n' "${tool}"
    failed=1
  fi
done

printf '%-20s %s / %s\n' "local platform" "$(uname -s)" "$(uname -m)"
[[ "$(uname -s)" == Darwin ]] || log "macOS is the documented controller platform; Linux may work but is not validated here."

if [[ ! -f "${PROJECT_ROOT}/terraform/terraform.tfvars" ]]; then
  log "terraform/terraform.tfvars is absent; copy the example and check the SSH public-key path."
fi

if [[ -z "${HCLOUD_TOKEN:-}" && ! -r "${PROJECT_ROOT}/.env" ]]; then
  log "Add HCLOUD_TOKEN to .env before planning or configuring."
fi
[[ ${failed} -eq 0 ]] || die "Install the missing local tools before continuing."

log "Pinned cost ceiling (ex VAT): €25.72/month, about €13.58 for 14 days. See docs/costs.md."
log "Preflight passed. No cloud API changes were made."

