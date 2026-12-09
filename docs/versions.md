# Version and compatibility matrix

Validated against official release metadata on 2026-12-09. Exact pins are centralized in `versions.yaml` and repeated where the target tool requires them.

| Component | Pin | Compatibility basis |
|---|---:|---|
| Ubuntu | 24.04 LTS | kubeadm host and Docker apt repository target |
| Kubernetes | 1.37.4 | Current supported patch release |
| containerd | 2.3.6 | LTS through April 2028; CRI v1 and systemd cgroups |
| Cilium | 1.20.5 | Current stable; official requirements test 1.36 and state newer Kubernetes uses API compatibility |
| kube-proxy | 1.37.4 | Retained; Cilium `kubeProxyReplacement=false` |
| Hetzner CCM | 1.39.3 | Current stable release; external cloud provider |
| Hetzner CSI chart | 2.24.3 | 2.24 added Kubernetes 1.37 support |
| Traefik chart / proxy | 43.1.0 / 3.8.0 | Current stable chart; standard Ingress only |
| Strimzi | 1.3.1 | Tests Kubernetes 1.32–1.37 |
| Apache Kafka | 4.3.2 | Supported by Strimzi 1.3.1; KRaft only |
| PostgreSQL | 18.7 Alpine 3.25 | Exact official image tag |
| Terraform hcloud provider | 1.71.0 | Current provider; location-based APIs |

Official references: [Kubernetes releases](https://kubernetes.io/releases/), [Cilium requirements](https://docs.cilium.io/en/latest/network/kubernetes/requirements/), [Cilium stable releases](https://github.com/cilium/cilium), [Strimzi downloads/support table](https://strimzi.io/downloads/), [Hetzner CCM releases](https://github.com/hetznercloud/hcloud-cloud-controller-manager/releases), [Hetzner CSI releases](https://github.com/hetznercloud/csi-driver/releases), [Traefik chart releases](https://github.com/traefik/traefik-helm-chart/releases), and [containerd lifecycle](https://github.com/containerd/containerd/blob/main/RELEASES.md).

Kubernetes 1.37 was selected because every essential integration explicitly supports it except Cilium’s published test matrix, which trails by one minor and documents compatibility with newer Kubernetes APIs. kube-proxy is retained as a conservative boundary. If a Cilium install-time API incompatibility is observed, pin Kubernetes 1.36.8; do not improvise a mixed-version install.

