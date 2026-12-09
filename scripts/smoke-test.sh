#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need_kubeconfig
need kubectl
need curl
need python3

b64decode() { python3 -c 'import base64,sys; sys.stdout.buffer.write(base64.b64decode(sys.stdin.buffer.read()))'; }

kc=(kubectl --kubeconfig="${KUBECONFIG_PATH}")
log_file="${WORK_DIR}/smoke-test.log"
: > "${log_file}"
smoke_topic=""
cleanup() {
  if [[ -n "${smoke_topic}" ]]; then
    "${kc[@]}" -n kafka exec lab-kafka-combined-0 -- bin/kafka-topics.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 --delete --topic "${smoke_topic}" >>"${log_file}" 2>&1 || true
  fi
  "${kc[@]}" -n learning-tests delete deployment,service,ingress,configmap infrastructure-smoke-app --ignore-not-found --wait=true >>"${log_file}" 2>&1 || true
  "${kc[@]}" -n learning-tests delete pod storage-smoke --ignore-not-found --wait=true >>"${log_file}" 2>&1 || true
  "${kc[@]}" -n learning-tests delete pvc storage-smoke --ignore-not-found --wait=true >>"${log_file}" 2>&1 || true
  "${kc[@]}" -n learning-tests delete secret smoke-postgresql-uri --ignore-not-found >>"${log_file}" 2>&1 || true
}
trap cleanup EXIT

"${kc[@]}" apply -f "${PROJECT_ROOT}/kubernetes/namespaces/namespaces.yaml" >>"${log_file}"

log "Testing dynamic provisioning and persistence across Pod replacement."
"${kc[@]}" apply -f "${PROJECT_ROOT}/kubernetes/test-workloads/storage-writer.yaml" >>"${log_file}"
"${kc[@]}" -n learning-tests wait pod/storage-smoke --for=condition=Ready --timeout=10m >>"${log_file}"
"${kc[@]}" -n learning-tests delete pod storage-smoke --wait=true >>"${log_file}"
"${kc[@]}" apply -f "${PROJECT_ROOT}/kubernetes/test-workloads/storage-reader.yaml" >>"${log_file}"
"${kc[@]}" -n learning-tests wait pod/storage-smoke --for=condition=Ready --timeout=10m >>"${log_file}"
"${kc[@]}" -n learning-tests logs storage-smoke | grep -q persistent-marker

log "Testing Kafka produce/consume and Admin metadata."
marker="smoke-$(date +%s)-$$"
smoke_topic="lab-${marker}"
"${kc[@]}" -n kafka exec lab-kafka-combined-0 -- bin/kafka-topics.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 --create --topic "${smoke_topic}" --partitions 1 --replication-factor 3 >>"${log_file}"
printf '%s\n' "${marker}" | "${kc[@]}" -n kafka exec -i lab-kafka-combined-0 -- bin/kafka-console-producer.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 --topic "${smoke_topic}" --producer-property acks=all >>"${log_file}" 2>&1
received="$("${kc[@]}" -n kafka exec lab-kafka-combined-0 -- bin/kafka-console-consumer.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 --topic "${smoke_topic}" --from-beginning --max-messages 1 --timeout-ms 15000 2>>"${log_file}")"
[[ "${received}" == "${marker}" ]] || die "Kafka did not return the smoke-test message."
"${kc[@]}" -n kafka exec lab-kafka-combined-0 -- bin/kafka-metadata-quorum.sh --bootstrap-server lab-kafka-kafka-bootstrap:9092 describe --status >>"${log_file}"

log "Testing PostgreSQL transaction."
pg_password="$("${kc[@]}" -n database get secret postgresql-credentials -o jsonpath='{.data.password}' | b64decode)"
"${kc[@]}" -n database exec postgresql-0 -- env PGPASSWORD="${pg_password}" psql -U lab -d lab -v ON_ERROR_STOP=1 -c 'BEGIN; CREATE TABLE IF NOT EXISTS infrastructure_smoke(id integer primary key); INSERT INTO infrastructure_smoke VALUES (1) ON CONFLICT DO NOTHING; COMMIT;' >>"${log_file}"
unset pg_password

log "Testing FastAPI connectivity to Kafka/PostgreSQL and Traefik routing."
pg_uri_b64="$("${kc[@]}" -n database get secret postgresql-credentials -o jsonpath='{.data.uri}')"
"${kc[@]}" -n learning-tests create secret generic smoke-postgresql-uri --from-literal="uri=$(printf '%s' "${pg_uri_b64}" | b64decode)" >>"${log_file}"
"${kc[@]}" apply -f "${PROJECT_ROOT}/kubernetes/test-workloads/smoke-app.yaml" >>"${log_file}"
"${kc[@]}" -n learning-tests rollout status deployment/infrastructure-smoke-app --timeout=10m >>"${log_file}"
curl --fail --silent --show-error --retry 10 --retry-delay 3 -H 'Host: lab.local' http://127.0.0.1:18080/healthz | tee -a "${log_file}" | grep -q '"status":"ok"'

log "Smoke tests passed. Disposable workloads are being removed; the Delete StorageClass removes its temporary volume."

