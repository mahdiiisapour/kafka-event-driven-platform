# Readiness report status

Repository validation and live environment verification are intentionally separate.

## Locally observed

- Terraform configuration: generated and validated after provider initialization.
- Official Helm charts: exact pinned values rendered locally for Cilium, Hetzner CCM, Hetzner CSI, Traefik, and Strimzi.
- Ansible playbook: syntax checked with the example inventory.
- YAML and shell scripts: parsed/static-checked with available local tools.
- Local environment: Apple Silicon macOS; Terraform, Ansible, Python, kubectl, Helm, Git, SSH, jq, yq, and Make present; ShellCheck absent.

## Not yet executed

All cloud and cluster acceptance criteria remain **NOT EXECUTED** until the user supplies secure credentials/inputs, approves the Terraform plan, and personally applies it. Specifically: actual server count and types, private networking, SSH, node readiness/allocatable capacity, CSI provisioning/persistence, Traefik routing, Kafka/KRaft health, producer/consumer/AdminClient behavior, PostgreSQL transaction/persistence, and end-to-end application connectivity.

After provisioning, `make configure` writes the observed report to ignored `work/readiness-report.md` and the detailed smoke log to `work/smoke-test.log`.

