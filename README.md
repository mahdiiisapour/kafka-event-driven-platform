# Kafka Event-Driven Platform

A hands-on platform for learning Kafka, Kubernetes, failure recovery, and
event-driven application patterns on self-managed infrastructure.

Terraform provisions a small Hetzner Cloud environment, Ansible builds the
Kubernetes cluster with `kubeadm`, and Strimzi operates Kafka in KRaft mode.
The platform intentionally keeps Kafka and PostgreSQL private so application
workloads exercise in-cluster service discovery rather than public endpoints.

## What this project demonstrates

- Reproducible Kubernetes infrastructure without a managed control plane
- A three-node Kafka 4.3.2 cluster with combined broker/controller roles
- Replicated topics with `min.insync.replicas=2` and unclean election disabled
- Declarative application topics managed by the Strimzi Topic Operator
- Persistent Kafka and PostgreSQL storage using Hetzner CSI volumes
- Controlled application ingress through Traefik and an SSH tunnel
- Smoke tests and failure experiments for brokers, storage, and consumers

This is a learning environment, not a production reference architecture. The
Kubernetes control plane, etcd, and PostgreSQL are each single-instance.

## Architecture

| Layer | Implementation |
| --- | --- |
| Infrastructure | Hetzner Cloud: one control-plane node, three worker nodes, and a private network |
| Kubernetes | Kubernetes 1.37.4, containerd, Cilium, and kube-proxy |
| Kafka | Strimzi-managed Kafka 4.3.2 in KRaft mode |
| Kafka topology | Three combined broker/controller pods, one per worker |
| Topic management | Strimzi Topic Operator for labeled `KafkaTopic` resources; Ansible for baseline lab topics |
| Data services | Single-instance PostgreSQL and persistent Hetzner CSI volumes |
| Access | Public authenticated Kubernetes API; private Kafka and PostgreSQL Services; Traefik over an SSH tunnel |

Kafka can tolerate one combined broker/controller outage while replicated
topics remain in sync. Losing two combined nodes removes the KRaft majority.
See [the architecture guide](docs/architecture.md) for network, capacity, and
availability details.

## Repository map

| Path | Purpose |
| --- | --- |
| `terraform/` | Hetzner servers, network, firewall, volumes, and provisioning integration |
| `ansible/` | Kubernetes bootstrap and platform reconciliation |
| `kubernetes/` | Strimzi, Kafka, PostgreSQL, storage, ingress, monitoring, and workload manifests |
| `scripts/` | Deployment, verification, smoke-test, tunnelling, and cleanup workflows |
| `docs/` | Architecture decisions, operations, experiments, costs, and troubleshooting |
| `versions.yaml` | Pinned platform and provider versions |

## Deploy a new lab

The validated controller is Apple Silicon macOS. Install Terraform, Ansible,
Python, kubectl, Helm, Git, SSH, jq, yq, and Make, then copy the local
configuration templates:

```bash
cp .env.example .env
chmod 600 .env
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

Set `HCLOUD_TOKEN` in `.env`, confirm `ssh_public_key_path` in
`terraform/terraform.tfvars`, and load a passphrase-protected SSH key into the
agent if necessary.

```bash
make preflight
make init
make validate
bash scripts/with-hcloud-token.sh terraform \
  -chdir=terraform apply \
  -input=false \
  -auto-approve \
  -var='configure_on_apply=true'
```

This provisions and configures the complete lab, deploys platform services,
and runs acceptance checks. Review the [deployment guide](docs/deployment.md)
and [cost notes](docs/costs.md) before creating billable resources.

> [!IMPORTANT]
> Terraform state is local and intentionally ignored by Git. On a second Mac,
> do not run `terraform apply`, import resources, or initialize replacement
> state for an existing lab. Transfer the original state securely or operate
> the existing cluster through Kubernetes only.

## Connect to an existing cluster

The generated client configuration is `work/kubeconfig`. It connects to the
control plane's public IPv4 while verifying the API certificate against the
private control-plane address.

```bash
export KUBECONFIG="$PWD/work/kubeconfig"
kubectl config current-context
kubectl get nodes
make status
```

Copy that file between controller machines only over an encrypted channel and
keep it at mode `600`; it contains cluster-administrator credentials. A raw
`/etc/kubernetes/admin.conf` fetched from the control plane normally points to
the private address and is not directly usable from a laptop. See the
[access guide](docs/access.md).

## Kafka and topic management

The Kafka cluster is named `lab-kafka` in namespace `kafka`. Its only baseline
listener is an internal plaintext listener on port `9092`:

```text
lab-kafka-kafka-bootstrap.kafka.svc.cluster.local:9092
```

Automatic topic creation is disabled. Application topics can be declared with
`KafkaTopic` resources labeled for `lab-kafka`; the Topic Operator reconciles
the Kubernetes resource with the actual Kafka topic.

For example, the learning `orders` topic uses six partitions, replication
factor three, minimum ISR two, and seven-day retention:

```yaml
apiVersion: kafka.strimzi.io/v1
kind: KafkaTopic
metadata:
  name: orders
  namespace: kafka
  labels:
    strimzi.io/cluster: lab-kafka
spec:
  partitions: 6
  replicas: 3
  config:
    min.insync.replicas: 2
    retention.ms: 604800000
    cleanup.policy: delete
```

Apply the resource and wait for reconciliation rather than creating the topic
manually through the Kafka CLI:

```bash
kubectl apply -f path/to/orders.yaml
kubectl -n kafka wait kafkatopic/orders \
  --for=condition=Ready \
  --timeout=5m
```

Verify both the operator and Kafka-side state:

```bash
kubectl -n kafka get deployment lab-kafka-entity-operator
kubectl -n kafka get kafkatopic orders
kubectl -n kafka exec lab-kafka-combined-0 -- \
  bin/kafka-topics.sh \
  --bootstrap-server lab-kafka-kafka-bootstrap:9092 \
  --describe \
  --topic orders
```

The topic description should report six partitions, replication factor three,
and three in-sync replicas for every partition. Topic ownership conventions
and operational commands are documented in the
[Kafka lab guide](docs/kafka-lab.md).

## Verification and experiments

Run the non-destructive platform checks:

```bash
make verify
make smoke-test
```

The deployment writes smoke-test output and a readiness report beneath the
ignored `work/` directory. The checks cover Kafka produce/consume, PostgreSQL
transactions, volume persistence, and Traefik routing.

Useful operational references:

- [Failure experiments](docs/failure-experiments.md)
- [Monitoring](docs/monitoring.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Container workflow](docs/container-workflow.md)
- [Cleanup and volume removal](docs/cleanup.md)

## Security boundaries

- Kafka and PostgreSQL are not exposed publicly.
- The Kubernetes API requires TLS client credentials and RBAC.
- Worker SSH is reached through the control plane over the private network.
- The optional security profile adds internal TLS, SCRAM authentication, ACLs,
  and the Strimzi User Operator without adding a public Kafka listener.
- Kubeconfigs, Terraform state, tokens, private keys, generated inventories,
  and the `work/` directory are ignored and must never be committed.

See [Kafka operations](docs/kafka-lab.md) for enabling and reverting the
optional security profile.
