# kafka-sre-lab

A reproducible, low-cost kubeadm Kubernetes lab on Hetzner Cloud for Kafka KRaft, Python backend engineering, distributed-systems practice, and controlled SRE experiments.

The repository creates exactly one control-plane node and three worker nodes. Kafka uses three combined broker/controller nodes with one replica per worker, PostgreSQL is single-instance, Traefik is a restricted NodePort, and Hetzner CSI provides persistent volumes. Terraform never applies or destroys infrastructure through this repository.

## Safety boundary

- `make plan` creates a saved plan only.
- There is no `apply` target.
- `make destroy-plan` creates a destroy plan only.
- Full destruction must be run personally and explicitly after reviewing the plan.
- Secrets, Terraform state, kubeconfigs, plans, generated inventory, and `.env` are ignored.
- Kafka and PostgreSQL have no public Service or Ingress.
- The public Kubernetes API, SSH, and Traefik NodePorts accept only configured administrator CIDRs.

## Quick start

1. Copy `.env.example` to `.env`, add a Hetzner read/write API token, run `chmod 600 .env`, and source it.
2. Copy `terraform/terraform.tfvars.example` to `terraform/terraform.tfvars`. Set an existing SSH public key and the current public `/32` for each Mac.
3. Run `make preflight`, `make init`, `make validate`, and `make plan`.
4. Review `work/terraform-plan.txt`, the resource counts, and [the cost estimate](docs/costs.md).
5. If and only if the plan is approved, personally run `terraform -chdir=terraform apply kafka-sre-lab.tfplan`.
6. Run `make configure`. This generates inventory, asks once to trust the new SSH host keys, configures the cluster, deploys the platform, runs disposable smoke tests, and writes `work/readiness-report.md`.
7. Export `KUBECONFIG="$PWD/work/kubeconfig"` and run `make status`.

See [deployment](docs/deployment.md), [secure access](docs/access.md), [Kafka exercises](docs/kafka-lab.md), and [cleanup](docs/cleanup.md).

## Command interface

```text
make preflight       local tools and configuration guardrails
make init            Terraform provider initialization
make validate        Terraform and Ansible static validation
make plan            saved infrastructure plan; never apply
make configure       complete, safe-to-rerun post-provisioning workflow
make deploy-platform reconcile cluster services after kubeadm exists
make smoke-test      disposable storage/Kafka/PostgreSQL/FastAPI/Ingress tests
make verify          write an observed readiness report
make kubeconfig      build public-endpoint kubeconfig from the fetched file
make status          concise live cluster status
make cleanup         remove disposable learning workloads only
make destroy-plan    saved destroy plan; never destroy
```

## Current state

All source and non-destructive local validation are supplied. Cloud provisioning and live acceptance checks remain intentionally unexecuted until a token, real administrator CIDRs, an SSH public key, and explicit plan approval are available. Nothing in this repository claims that a cloud component is currently installed.

