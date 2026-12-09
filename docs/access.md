# Secure access from both Macs

Add each Mac’s current public `/32` to `admin_cidrs` before planning. If either address changes, update the variable and run a new Terraform plan/apply to modify only firewall rules.

The generated kubeconfig uses the control-plane Primary IPv4 because kubeadm includes that address in the API certificate SAN. Copy `work/kubeconfig` to the second Mac through an encrypted channel such as AirDrop with both devices controlled, an encrypted removable drive, or an end-to-end encrypted secret transfer. Set mode 600. Never email it, paste it into chat, or commit it.

```bash
export KUBECONFIG=/secure/path/kafka-sre-lab.kubeconfig
kubectl get nodes
```

For application ingress, add a local hosts entry pointing the chosen hostname to the control-plane public IPv4, then include port 30080:

```text
203.0.113.10 api.lab.local
```

```bash
curl http://api.lab.local:30080/healthz
```

Alternatively use `kubectl port-forward -n learning-apps service/my-api 8000:80`. Kafka is accessed only from in-cluster Pods and Jobs. PostgreSQL is ClusterIP-only; use an in-cluster debug Pod or a temporary, local-only port-forward when needed.

SSH host keys are collected into `work/known_hosts`; configuration pauses once so fingerprints can be compared with the Hetzner console before trust. Set `ACCEPT_SSH_HOST_KEYS=yes` only after independently validating them.

