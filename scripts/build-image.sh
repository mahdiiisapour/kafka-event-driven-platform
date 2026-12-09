#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need docker

context="${1:-.}"
tag="${2:-${REGISTRY:-}/$IMAGE_NAME}"
[[ -n "${tag}" && "${tag}" != "/" ]] || die "Set REGISTRY and IMAGE_NAME, or pass an explicit image tag as argument 2."
version="${VERSION:-$(git -C "${context}" rev-parse --short HEAD 2>/dev/null || date +%Y%m%d%H%M%S)}"
full_tag="${tag}:${version}"

docker buildx inspect kafka-sre-lab-builder >/dev/null 2>&1 || docker buildx create --name kafka-sre-lab-builder --use >/dev/null
docker buildx use kafka-sre-lab-builder
docker buildx build --platform linux/amd64 --tag "${full_tag}" --push "${context}"
log "Pushed ${full_tag}. The amd64 platform matches CX23 workers."

