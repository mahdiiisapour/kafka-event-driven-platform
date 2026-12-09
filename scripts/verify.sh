#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need_kubeconfig
need kubectl

kc=(kubectl --kubeconfig="${KUBECONFIG_PATH}")
report="${WORK_DIR}/readiness-report.md"
timestamp="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"

{
  echo "# Kafka SRE Lab readiness report"
  echo
  echo "Generated: ${timestamp}"
  echo
  echo "## Nodes and allocatable resources"
  echo
  echo '```text'
  "${kc[@]}" get nodes -o custom-columns='NAME:.metadata.name,READY:.status.conditions[?(@.type=="Ready")].status,CPU:.status.allocatable.cpu,MEMORY:.status.allocatable.memory,PROVIDER:.spec.providerID'
  echo '```'
  echo
  echo "## Persistent volumes"
  echo
  echo '```text'
  "${kc[@]}" get pvc -A
  echo '```'
  echo
  echo "## Platform health"
  echo
  echo '```text'
  "${kc[@]}" get pods -n ingress-system
  "${kc[@]}" get pods -n strimzi-system
  "${kc[@]}" get pods -n kafka
  "${kc[@]}" get pods -n database
  echo '```'
  echo
  echo "## Kafka and KRaft"
  echo
  echo '```text'
  "${kc[@]}" get kafka,kafkanodepool -n kafka
  "${kc[@]}" -n kafka exec lab-kafka-combined-0 -- bin/kafka-metadata-quorum.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 describe --status
  "${kc[@]}" -n kafka exec lab-kafka-combined-0 -- bin/kafka-topics.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 --describe
  echo '```'
  echo
  echo "## Test status"
  echo
  if [[ -s "${WORK_DIR}/smoke-test.log" ]]; then
    echo "Smoke test log exists: storage persistence, Kafka produce/consume, Admin metadata, PostgreSQL transaction, FastAPI dependency connectivity, and Traefik routing were executed."
  else
    echo "NOT EXECUTED: make smoke-test has not produced a log."
  fi
  echo
  echo "Known limitation: this is a one-control-plane learning cluster; control-plane failure makes the Kubernetes API unavailable."
} > "${report}"

[[ "$("${kc[@]}" get nodes --no-headers | wc -l | tr -d ' ')" == 4 ]] || die "Expected exactly four Kubernetes nodes."
"${kc[@]}" wait --for=condition=Ready nodes --all --timeout=2m >/dev/null
"${kc[@]}" -n kafka wait kafka/lab-kafka --for=condition=Ready --timeout=2m >/dev/null
"${kc[@]}" -n database exec postgresql-0 -- pg_isready -U lab -d lab >/dev/null
log "Verification passed. Report: work/readiness-report.md"

