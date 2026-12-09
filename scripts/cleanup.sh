#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need_kubeconfig
kubectl --kubeconfig="${KUBECONFIG_PATH}" delete all,configmap,secret,ingress,pvc -n learning-tests -l app.kubernetes.io/managed-by=lab-user --ignore-not-found
kubectl --kubeconfig="${KUBECONFIG_PATH}" -n learning-tests delete deployment,service,ingress,configmap infrastructure-smoke-app --ignore-not-found
kubectl --kubeconfig="${KUBECONFIG_PATH}" -n learning-tests delete pod storage-smoke --ignore-not-found
kubectl --kubeconfig="${KUBECONFIG_PATH}" -n learning-tests delete pvc storage-smoke --ignore-not-found
kubectl --kubeconfig="${KUBECONFIG_PATH}" delete all,configmap,secret,ingress,pvc -n learning-apps -l app.kubernetes.io/managed-by=lab-user --ignore-not-found
log "Removed disposable and user-labelled learning workloads. Namespaces, credentials, Kafka, PostgreSQL, and platform resources remain."

