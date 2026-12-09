#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need ssh
need jq

[[ -s "${WORK_DIR}/ssh-endpoint.json" ]] || die "Missing work/ssh-endpoint.json. Run make configure or copy it from the provisioning Mac."
[[ -s "${WORK_DIR}/known_hosts" ]] || die "Missing work/known_hosts. Run make configure or copy the verified host keys."
public_ip="$(jq -er '.public_ipv4' "${WORK_DIR}/ssh-endpoint.json")"
private_ip="$(jq -er '.private_ip' "${WORK_DIR}/ssh-endpoint.json")"
host_key_alias="$(jq -er '.ssh_host_key_alias // .public_ipv4' "${WORK_DIR}/ssh-endpoint.json")"

log "Opening SSH tunnel for Traefik on 127.0.0.1:18080."
exec ssh -NT -o BatchMode=yes -o StrictHostKeyChecking=yes \
  -o "UserKnownHostsFile=${WORK_DIR}/known_hosts" \
  -o "HostKeyAlias=${host_key_alias}" \
  -o ControlPath=none \
  -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -o ServerAliveCountMax=3 \
  -L "127.0.0.1:18080:${private_ip}:30080" \
  "root@${public_ip}"
