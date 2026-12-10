# Kafka lab guide

Bootstrap address inside Kubernetes:

```text
lab-kafka-kafka-bootstrap.kafka.svc.cluster.local:9092
```

The baseline plaintext listener is safe only because it is ClusterIP-only and the Hetzner firewall exposes no Kafka port. Automatic topic creation is disabled. The Strimzi Topic Operator reconciles declarative `KafkaTopic` resources labeled for `lab-kafka`; topics without a matching `KafkaTopic` remain unmanaged by the operator.

Topic ownership:

- Infrastructure-managed: the six documented baseline topics, created idempotently by Ansible.
- Declarative application topics: `KafkaTopic` resources reconciled by the Strimzi Topic Operator.
- Application-managed: topics your management API owns through AdminClient and its database state, provided no matching `KafkaTopic` exists.
- Exercise topics: disposable topics created directly through CLI/AdminClient.

Check Topic Operator and topic reconciliation:

```bash
kubectl -n kafka get deployment,pods -l strimzi.io/cluster=lab-kafka
kubectl -n kafka get kafkatopic
kubectl -n kafka wait kafkatopic/orders --for=condition=Ready --timeout=5m
```

Useful commands:

```bash
kubectl -n kafka exec lab-kafka-combined-0 -- \
  bin/kafka-topics.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 --describe

kubectl -n kafka exec lab-kafka-combined-0 -- \
  bin/kafka-consumer-groups.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 --all-groups --describe

kubectl -n kafka exec lab-kafka-combined-0 -- \
  bin/kafka-metadata-quorum.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 describe --status
```

Use unique group IDs for offset-reset practice. Stop the consumers first, confirm the group is inactive, then run `kafka-consumer-groups.sh --reset-offsets --dry-run` before repeating with `--execute`. Never reset a group used by an exercise you intend to preserve.

## Optional security profile

The profile changes the only listener to internal TLS + SASL/SCRAM, enables ACL authorization and the Strimzi User Operator, and creates a prefix-limited `lab-client` user. It remains internal; no public listener is added.

```bash
kubectl -n kafka patch kafka lab-kafka --type merge --patch-file kubernetes/kafka/secure-profile.patch.yaml
kubectl apply -f kubernetes/kafka/secure-user.yaml
kubectl -n kafka wait kafka/lab-kafka --for=condition=Ready --timeout=15m
```

Client CA, user certificate material where applicable, and SCRAM credentials are stored in Strimzi-managed Secrets. Mount or copy only the needed keys into a learning workload; do not print them. To revert, delete the `KafkaUser`, apply `baseline-listener.patch.yaml` as a merge patch, and wait for readiness.

