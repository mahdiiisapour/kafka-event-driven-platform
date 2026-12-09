# Optional lightweight monitoring profile

Monitoring is not installed by the default workflow. The optional profile contains one ephemeral Prometheus instance, no operator, no Grafana, no persistent volume, and six-hour retention. It discovers only Pods explicitly annotated for scraping.

```bash
kubectl apply -f kubernetes/monitoring/prometheus.yaml
kubectl -n monitoring rollout status deployment/prometheus
kubectl -n monitoring port-forward service/prometheus 9090:9090
```

The base Kafka resource does not enable JMX metrics. Add Strimzi’s JMX Prometheus Exporter `metricsConfig` and an annotated metrics port only for the exercise that needs it, using the example matching Strimzi 1.3.1. Remove the profile afterward:

```bash
kubectl delete -f kubernetes/monitoring/prometheus.yaml
```

On 4 GiB workers, enable monitoring only after scaling down unneeded learning applications. The Prometheus limit is 768 MiB; memory pressure is a signal to resize workers to CX33 rather than weakening kubelet reservations.

