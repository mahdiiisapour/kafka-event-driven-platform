# Controlled failure experiments

Run only one experiment at a time, record a healthy baseline, and keep a second terminal open with Events and Kafka status. The helper script prints or performs explicit, bounded operations; it never runs during installation.

## Kafka node unavailability

Strimzi normally recreates failed Pods. To sustain the failure window, scale the Strimzi operator to zero, delete exactly one Kafka Pod, observe, and restore the operator:

```bash
scripts/failure-experiment.sh kafka-stop 0
# observe leaders, ISR, acks=all, min ISR, and KRaft status
scripts/failure-experiment.sh kafka-restore
```

The stop command refuses invalid node indices and verifies that the other two Kafka Pods are ready. Restoration scales the operator back to one and waits for Kafka readiness and zero under-replicated partitions.

## Consumer or application termination

Scale the Deployment to zero rather than repeatedly deleting an immediately recreated Pod. Record the original replica count first, scale to zero, observe group membership and rebalancing, then restore the recorded count. For abrupt termination behavior use `kubectl delete pod --grace-period=0 --force` once; for graceful shutdown use normal Deployment scaling and watch termination logs.

## PostgreSQL unavailability

```bash
scripts/failure-experiment.sh postgres-stop
# observe retry, timeout, circuit-breaking, or outbox behavior
scripts/failure-experiment.sh postgres-restore
```

The PVC remains intact. Do not delete the PVC for an availability experiment.

## KRaft quorum loss

This is intentionally not automated. Losing two combined nodes removes the controller majority and two brokers. Only perform it after exporting any data you care about, stopping the Strimzi operator, confirming synthetic data only, and accepting that manual recovery may be required. Restore both missing nodes before scaling Strimzi back to one. Independent controller-only failure testing requires a separate controller node pool and more memory.

