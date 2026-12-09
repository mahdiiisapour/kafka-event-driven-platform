# Cleanup and cost control

## Disposable workloads only

`make cleanup` deletes `learning-tests` and workloads in `learning-apps` carrying `app.kubernetes.io/managed-by=lab-user`. Kafka, PostgreSQL, operators, and data PVCs remain.

## Platform removal

Before removing Kafka or PostgreSQL, assume data loss. Export anything needed. Kafka and PostgreSQL use the `hcloud-volumes` StorageClass with `Retain`; deleting their PVCs does not automatically delete the Hetzner volumes. This is intentional protection.

```bash
kubectl delete -f kubernetes/kafka/cluster.yaml
kubectl delete -f kubernetes/postgresql/postgresql.yaml
kubectl get pv
```

After confirming data is disposable, explicitly delete retained volumes from the Hetzner console or import/manage them through an approved process. Never assume deleting servers removes detached volumes.

## Full infrastructure destruction

First generate and review a destroy plan:

```bash
make destroy-plan
terraform -chdir=terraform show destroy.tfplan
```

The repository does not run destroy. After deleting or explicitly accounting for CSI-created retained volumes, the user may personally execute the reviewed Terraform destroy plan. Then verify in the Hetzner console/API that no resources remain with `project=kafka-sre-lab`:

- servers: zero
- Primary IPv4 addresses: zero
- volumes: zero, including retained CSI volumes
- load balancers: zero
- floating IPs: zero
- snapshots/backups: zero
- networks/firewalls/SSH keys: zero if no longer needed

Destroying Kafka/PostgreSQL volumes is irreversible. Retained volumes continue billing even when detached. Servers also continue billing while powered off; deletion, not shutdown, stops server billing.

