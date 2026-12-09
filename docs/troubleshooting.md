# Troubleshooting

Start with `make status`, then Kubernetes Events ordered by time:

```bash
kubectl get events -A --sort-by=.lastTimestamp
kubectl describe node NODE
kubectl -n strimzi-system logs deployment/strimzi-cluster-operator
kubectl -n kafka get kafka lab-kafka -o yaml
```

## Nodes remain uninitialized

Check the `hcloud-cloud-controller-manager` Pod and its Secret references. The token must have read/write access to the project and the `network` key must match the Terraform network ID. Do not print the token. Confirm provider IDs with `kubectl get nodes -o custom-columns=NAME:.metadata.name,PROVIDER:.spec.providerID`.

## Cilium or cross-node traffic fails

Confirm UDP 8472 is allowed only from the private node CIDR, the Cilium MTU is 1400, nodes advertise `10.10.0.x`, and the Pod CIDR does not overlap local/VPN networks. Use `kubectl -n kube-system exec ds/cilium -- cilium-dbg status` and CoreDNS logs. kube-proxy is intentionally enabled.

## PVC remains Pending

`WaitForFirstConsumer` means a PVC can remain Pending until its Pod is schedulable. Check CSI controller/node Pods, node topology labels, Pod scheduling Events, the token Secret, and Hetzner project volume limits. Do not repeatedly delete retained production PVCs.

## Kafka is NotReady

Check Kafka CR conditions, the three broker logs, PVC binding, required anti-affinity, and worker memory. All three workers are needed for initial scheduling. `min.insync.replicas=2` means writes with `acks=all` fail when only one ISR remains; that is expected.

## Terraform safety

If local state already exists, back it up and run `terraform -chdir=terraform plan` before any change. Never delete or import state as a troubleshooting shortcut. A plan showing replacement of all servers usually means the wrong working directory, state file, or project token.

