# Hardened Multi-Tenant EKS Platform, GitOps & FinOps Foundation (`ap-southeast-2`)

Production-grade Amazon EKS reference architecture built with **Terraform (Persistent + Runtime split)**, **Karpenter Spot Consolidation**, **Argo CD GitOps Sync Waves**, **EKS Pod Identity**, **Kyverno**, **Falco**, **External Secrets Operator**, **Velero**, **Prometheus/Grafana**, **OpenTelemetry**, **Robusta**, and **OpenCost**.

## Quick Start
1. Run `bash scripts/bootstrap.sh` to provision persistent storage/ECR, runtime Private VPC + EKS + Karpenter, and Argo CD add-ons.
2. Run `bash scripts/nightly-teardown.sh` at the end of every session to tear down runtime compute while keeping ECR/S3 intact.
