# Cost estimate

Estimate as of 2026-12-09 for Nuremberg (`nbg1`), excluding VAT.

| Resource | Quantity | Unit price | Monthly cap | Approx. hourly |
|---|---:|---:|---:|---:|
| CX23, 2 vCPU/4 GiB | 4 | €5.49/month or €0.0088/hour | €21.96 | €0.0352 |
| Primary IPv4 | 4 | €0.50/month | €2.00 | €0.00274 prorated |
| CSI volume storage | 40 GiB | €0.044/GiB-month | €1.76 | €0.00241 prorated |
| Private network | 1 | free | €0.00 | €0.00 |
| Hetzner firewall | 1 | free | €0.00 | €0.00 |
| Load balancer | 0 | — | €0.00 | €0.00 |
| **Total** | | | **€25.72/month** | **about €0.04035/hour** |

At 336 hours, the approximate 14-day charge is **€13.56–€13.58 excluding VAT**, depending on hourly rounding. The monthly server price is a cap; deleted resources are billed hourly. Storage consists of three 10 GiB Kafka volumes and one 10 GiB PostgreSQL volume. The smoke test briefly creates one additional 10 GiB volume using a `Delete` reclaim policy, so its transient cost is fractions of a cent; the script removes it.

Prices are from Hetzner’s [June 2026 cloud price table](https://docs.hetzner.com/general/infrastructure-and-availability/price-adjustment/), [current Primary IPv4 pricing](https://docs.hetzner.com/general/infrastructure-and-availability/ipv4-pricing/), and [block-storage pricing](https://www.hetzner.com/cloud/#block-storage). Hetzner lists these prices excluding VAT. Confirm the final account-specific plan and console estimate before apply.

No backups, snapshots, floating IPs, load balancers, domains, or paid registries are included. Every billable Terraform resource carries the `project=kafka-sre-lab` and `cost-center=kafka-sre-lab` labels. CSI-created volumes also carry Kubernetes PVC metadata labels from the driver.

