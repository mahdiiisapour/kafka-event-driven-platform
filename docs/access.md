# Access from both Macs

The control plane's public IPv4 accepts key-authenticated SSH on port 22 and Kubernetes API connections on port 6443 from any IPv4 address. Kubernetes checks client credentials and applies RBAC. Worker SSH uses the private network via the control plane.

`make configure` enrolls the control-plane SSH host key after you compare its fingerprint with the server console. It learns the worker host keys through the verified connection over the private network. SSH uses the saved key for each Hetzner server ID, so a replacement server can enroll its own key even when it receives the same IP address.

## Kubernetes

From the repository root:

```bash
kubectl --kubeconfig work/kubeconfig get nodes
```

The kubeconfig connects directly to the control plane's public IPv4 and verifies TLS using the cluster CA and the certificate's private IP. To use it on the second Mac, copy `work/kubeconfig` over an encrypted connection and set its permissions to mode 600. It carries Kubernetes administrator credentials.

## Traefik

For private application ingress from the Mac, copy `work/ssh-endpoint.json` and `work/known_hosts` as well. Load the registered SSH key with `ssh-add` if it is passphrase-protected. Leave `make tunnel` running, then query the ingress from another terminal.

```bash
curl -H 'Host: api.lab.local' http://127.0.0.1:18080/healthz
```

Use the hostname from your app's Ingress rule. For browser access, add that hostname to your Mac's hosts file with address `127.0.0.1` and open it on port 18080. You can also forward a Service directly with `kubectl port-forward -n learning-apps service/my-api 8000:80`. Kafka and PostgreSQL use internal Services.

