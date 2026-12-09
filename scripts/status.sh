#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
need_kubeconfig
kubectl --kubeconfig="${KUBECONFIG_PATH}" get nodes -o wide
kubectl --kubeconfig="${KUBECONFIG_PATH}" get pods -A
kubectl --kubeconfig="${KUBECONFIG_PATH}" get pvc -A
kubectl --kubeconfig="${KUBECONFIG_PATH}" get kafka,kafkanodepool -n kafka
kubectl --kubeconfig="${KUBECONFIG_PATH}" get ingress -A

