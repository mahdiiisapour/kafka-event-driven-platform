#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need jq

if [[ -n "${LAB_ANSIBLE_INVENTORY:-}" ]]; then
  inventory_json="${LAB_ANSIBLE_INVENTORY}"
  network_id="${LAB_NETWORK_ID:?Missing Terraform network ID}"
  control_plane="${LAB_CONTROL_PLANE:?Missing Terraform control-plane data}"
  workers="${LAB_WORKERS:?Missing Terraform worker data}"
else
  need terraform
  inventory_json="$(terraform -chdir="${PROJECT_ROOT}/terraform" output -json ansible_inventory)" || die "Terraform outputs unavailable; complete apply first."
  network_id="$(terraform -chdir="${PROJECT_ROOT}/terraform" output -json network | jq -er '.id')"
  control_plane="$(terraform -chdir="${PROJECT_ROOT}/terraform" output -json control_plane)"
  workers="$(terraform -chdir="${PROJECT_ROOT}/terraform" output -json workers)"
fi

jq --arg network_id "${network_id}" --argjson control "${control_plane}" --argjson workers "${workers}" '
  (.control_plane | to_entries[0].value.ansible_host) as $jump |
  ("hcloud-" + ($control.id | tostring)) as $control_alias |
  ($workers | INDEX(.name)) as $worker_servers |
  {
  all: {
    children: {
      control_plane: {hosts: (.control_plane | with_entries(
        .value.network_id = $network_id |
        .value.ansible_ssh_common_args = ("-o HostKeyAlias=" + $control_alias)
      ))},
      workers: {hosts: (.workers | with_entries(
        ($worker_servers[.key].id // error("Worker server ID missing")) as $worker_id |
        .value.ssh_host_key_alias = ("hcloud-" + ($worker_id | tostring)) |
        .value.ansible_ssh_common_args =
          ("-o HostKeyAlias=" + .value.ssh_host_key_alias +
           " -o ProxyCommand=\"ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=work/known_hosts -o HostKeyAlias=" + $control_alias + " -W %h:%p root@" + $jump + "\"")
      ))},
      k8s_cluster: {children: {control_plane: {}, workers: {}}}
    }
  }
}' <<<"${inventory_json}" > "${PROJECT_ROOT}/ansible/inventory/hosts.yml"
chmod 600 "${PROJECT_ROOT}/ansible/inventory/hosts.yml"
jq -e '{public_ipv4, private_ip, ssh_host_key_alias: ("hcloud-" + (.id | tostring))} | select(.public_ipv4 and .private_ip)' \
  <<<"${control_plane}" > "${WORK_DIR}/ssh-endpoint.json"
log "Generated ansible/inventory/hosts.yml from Terraform outputs."

