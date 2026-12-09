#!/usr/bin/env bash
set -Eeuo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"

find "${root}/scripts" "${root}/tests" -type f -name '*.sh' -print0 | xargs -0 -n1 bash -n
find "${root}/kubernetes" "${root}/ansible" -type f \( -name '*.yaml' -o -name '*.yml' \) -print0 | while IFS= read -r -d '' file; do
  yq eval-all 'true' "${file}" >/dev/null
done

grep -q 'worker_count == 3' "${root}/terraform/variables.tf"
if rg -n 'terraform (apply|destroy)|terraform.*state (rm|mv)' "${root}/Makefile" "${root}/scripts" --glob '!terraform-plan.sh'; then
  echo "Forbidden Terraform mutation found in automation." >&2
  exit 1
fi
if [[ "$(rg -l 'source_ips\s*=.*(0\.0\.0\.0/0|::/0)' "${root}/terraform" --glob '*.tf')" != "${root}/terraform/modules/cluster/main.tf" ]]; then
  echo "Public firewall rules must be defined in the cluster module." >&2
  exit 1
fi
if rg -n 'image:\s*\S+:latest\b' "${root}/kubernetes"; then
  echo "Floating latest image tag found." >&2
  exit 1
fi

echo "Static repository checks passed."
