#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
[[ $# -gt 0 ]] || die "Pass a command to run with HCLOUD_TOKEN."
load_hcloud_token
exec "$@"
