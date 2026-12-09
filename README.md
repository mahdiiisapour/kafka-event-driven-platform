# Kafka Event-Driven Platform

A self-managed Kafka platform on Kubernetes and Hetzner Cloud. Terraform provisions the infrastructure, Ansible configures Kubernetes with kubeadm, and Strimzi manages Kafka.

## Architecture

| Layer | Configuration |
| --- | --- |
| Kubernetes | One control-plane node, three workers, and Cilium networking over a private Hetzner network |
| Kafka | Three combined broker and KRaft controller nodes, one per worker |
| Database and storage | Single-instance PostgreSQL. Hetzner CSI provisions persistent volumes for Kafka and PostgreSQL. |
| Access | Public, authenticated Kubernetes API. Traefik serves application ingress, and Kafka and PostgreSQL use internal Services. |

The Kubernetes control plane and PostgreSQL are single-instance. Kafka can tolerate one broker/controller outage when topics use replication factor three and the remaining replicas are in sync. [Architecture details](docs/architecture.md)

## Deployment

Copy the configuration templates from the repository root:

```bash
cp .env.example .env
chmod 600 .env
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

Set `HCLOUD_TOKEN` in `.env` and check `ssh_public_key_path` in `terraform/terraform.tfvars`. If your SSH private key has a passphrase, load it with `ssh-add`.

```bash
make preflight
make init
bash scripts/with-hcloud-token.sh terraform -chdir=terraform apply -input=false -auto-approve -var='configure_on_apply=true'
```

The apply provisions the infrastructure, configures the cluster, deploys the platform services, and runs smoke tests. [Prerequisites and saved-plan workflow](docs/deployment.md)

## Verification

```bash
export KUBECONFIG="$PWD/work/kubeconfig"
kubectl get nodes
kubectl -n kafka get kafka,kafkanodepool
kubectl get pvc -A
```

The kubeconfig connects directly to the control plane’s public IP over TLS. Deployment records smoke test results in `work/smoke-test.log` and writes the readiness report to `work/readiness-report.md`. The checks cover Kafka produce and consume, PostgreSQL transactions, volume persistence, and Traefik routing. [Access guide](docs/access.md)

## Operations

- [Kafka operations](docs/kafka-lab.md)
- [Failure scenarios](docs/failure-experiments.md)
- [Resource costs](docs/costs.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Teardown and volume cleanup](docs/cleanup.md)
