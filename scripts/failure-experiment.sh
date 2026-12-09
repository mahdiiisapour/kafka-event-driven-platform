#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need_kubeconfig
kc=(kubectl --kubeconfig="${KUBECONFIG_PATH}")

case "${1:-}" in
  kafka-stop)
    node="${2:-}"
    [[ "${node}" =~ ^[0-2]$ ]] || die "Usage: $0 kafka-stop <0|1|2>"
    ready="$("${kc[@]}" -n kafka get pods -l strimzi.io/cluster=lab-kafka --field-selector=status.phase=Running --no-headers | wc -l | tr -d ' ')"
    [[ "${ready}" -eq 3 ]] || die "Kafka does not start from three Running Pods."
    "${kc[@]}" -n strimzi-system scale deployment/strimzi-cluster-operator --replicas=0
    "${kc[@]}" -n strimzi-system rollout status deployment/strimzi-cluster-operator --timeout=2m || true
    "${kc[@]}" -n kafka delete pod "lab-kafka-combined-${node}" --wait=true
    log "Kafka node ${node} is stopped and Strimzi reconciliation is paused. Run kafka-restore when finished."
    ;;
  kafka-restore)
    "${kc[@]}" -n strimzi-system scale deployment/strimzi-cluster-operator --replicas=1
    "${kc[@]}" -n strimzi-system rollout status deployment/strimzi-cluster-operator --timeout=5m
    "${kc[@]}" -n kafka wait kafka/lab-kafka --for=condition=Ready --timeout=15m
    under_replicated="$("${kc[@]}" -n kafka exec lab-kafka-combined-0 -- bin/kafka-topics.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 --describe --under-replicated-partitions)"
    [[ -z "${under_replicated}" ]] || die "Under-replicated partitions remain: ${under_replicated}"
    ;;
  postgres-stop)
    "${kc[@]}" -n database scale statefulset/postgresql --replicas=0
    "${kc[@]}" -n database rollout status statefulset/postgresql --timeout=3m
    ;;
  postgres-restore)
    "${kc[@]}" -n database scale statefulset/postgresql --replicas=1
    "${kc[@]}" -n database rollout status statefulset/postgresql --timeout=5m
    ;;
  *) die "Usage: $0 {kafka-stop <0|1|2>|kafka-restore|postgres-stop|postgres-restore}" ;;
esac

