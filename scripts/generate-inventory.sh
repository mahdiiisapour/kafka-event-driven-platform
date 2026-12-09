#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need terraform
need jq

inventory_json="$(terraform -chdir="${PROJECT_ROOT}/terraform" output -json ansible_inventory)" || die "Terraform outputs unavailable; complete apply first."
network_id="$(terraform -chdir="${PROJECT_ROOT}/terraform" output -json network | jq -r '.id')"

jq --arg network_id "${network_id}" '{
  all: {
    children: {
      control_plane: {hosts: (.control_plane | with_entries(.value.network_id = $network_id))},
      workers: {hosts: .workers},
      k8s_cluster: {children: {control_plane: {}, workers: {}}}
    }
  }
}' <<<"${inventory_json}" > "${PROJECT_ROOT}/ansible/inventory/hosts.yml"
chmod 600 "${PROJECT_ROOT}/ansible/inventory/hosts.yml"
log "Generated ansible/inventory/hosts.yml from Terraform outputs."

