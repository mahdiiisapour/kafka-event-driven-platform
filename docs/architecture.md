# Architecture

```mermaid
flowchart TB
  M1[Mac 1] -->|SSH 22 with local forwarding| FW[Hetzner Firewall]
  M2[Mac 2] -->|SSH 22 with local forwarding| FW
  FW --> CP[CX23 control plane\n10.10.0.10]
  W1[CX23 worker 1\n10.10.0.20]
  W2[CX23 worker 2\n10.10.0.21]
  W3[CX23 worker 3\n10.10.0.22]
  CP <-->|private network| W1
  CP <-->|private network| W2
  CP <-->|private network| W3
  subgraph Kubernetes
    TR[Traefik NodePort\n30080/30443]
    K1[Kafka broker/controller 0]
    K2[Kafka broker/controller 1]
    K3[Kafka broker/controller 2]
    PG[PostgreSQL single replica]
    APPS[learning-apps]
  end
  W1 --- K1
  W2 --- K2
  W3 --- K3
  APPS -->|ClusterIP| K1
  APPS -->|ClusterIP| PG
  TR --> APPS
  K1 --- V1[10 GiB RWO]
  K2 --- V2[10 GiB RWO]
  K3 --- V3[10 GiB RWO]
  PG --- V4[10 GiB RWO]
```

## Networking decisions

- Node traffic uses `10.10.0.0/16`; Pods use `10.244.0.0/16`; Services use `10.96.0.0/12`.
- Cilium uses VXLAN with MTU 1400 and NetworkPolicy support. kube-proxy remains enabled to reduce lab complexity; Cilium does not replace it.
- Each node has a labeled Primary IPv4 for package/image egress and controlled administration. Private-only workers would require a separately tested IPv6 or NAT egress design.
- The control plane accepts public IPv4 connections for key-authenticated SSH and the TLS-authenticated Kubernetes API. Traefik traffic can be forwarded over SSH. Workers accept SSH over the private network via the control plane.
- The control-plane taint remains, so application and data workloads use only workers.

## Capacity

Each CX23 has 2 vCPU and 4 GiB RAM. Kubelet reserves 200m CPU and 512 MiB RAM per node, with a 250 MiB hard memory eviction threshold. A typical worker exposes roughly 1.8 CPU and 3.5 GiB before DaemonSet overhead. Kafka requests 250m/1 GiB and uses a 768 MiB heap per worker. One worker also carries PostgreSQL (100m/256 MiB), and platform operators share the workers.

This fits the initial learning profile with modest headroom. It is intentionally too small for the optional monitoring profile plus several large learning applications at once. If memory pressure appears, the smallest adjustment is changing workers to CX33 (4 vCPU, 8 GiB), not adding nodes.

## Availability limitations

The Kubernetes control plane and etcd are single-instance. Kafka tolerates one broker/controller loss under normal replicated-topic settings, but loss of two combined nodes loses the KRaft majority. A combined-node outage removes both one broker and one controller. Independent controller-only experiments need a later split node-pool topology.

