# Kafka lab guide

Bootstrap address inside Kubernetes:

```text
lab-kafka-kafka-bootstrap.kafka.svc.cluster.local:9092
```

The baseline plaintext listener is safe only because it is ClusterIP-only and the Hetzner firewall exposes no Kafka port. Automatic topic creation is disabled. Baseline topics are created once through Kafka CLI rather than `KafkaTopic` resources, and the Topic Operator is not deployed. Consequently, AdminClient changes to baseline or exercise topics are not reverted by Strimzi.

Topic ownership:

- Infrastructure-managed: the six documented baseline topics, created idempotently by Ansible.
- Application-managed: topics your management API owns through AdminClient and its database state.
- Exercise topics: disposable topics created directly through CLI/AdminClient.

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

