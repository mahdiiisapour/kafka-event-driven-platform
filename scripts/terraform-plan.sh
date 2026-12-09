#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need terraform
load_hcloud_token
[[ -f "${PROJECT_ROOT}/terraform/terraform.tfvars" ]] || die "Copy terraform.tfvars.example to terraform.tfvars and check the SSH public-key path."

terraform -chdir="${PROJECT_ROOT}/terraform" fmt -check -recursive
terraform -chdir="${PROJECT_ROOT}/terraform" validate
terraform -chdir="${PROJECT_ROOT}/terraform" plan -out=kafka-sre-lab.tfplan
terraform -chdir="${PROJECT_ROOT}/terraform" show -no-color kafka-sre-lab.tfplan > "${WORK_DIR}/terraform-plan.txt"

log "Saved plan: terraform/kafka-sre-lab.tfplan"
log "Review work/terraform-plan.txt. Apply is intentionally not automated."
log "If approved, run: bash scripts/with-hcloud-token.sh terraform -chdir=terraform apply kafka-sre-lab.tfplan"

