# Hardened EKS GitOps, DevSecOps & FinOps Platform

An automated, multi-tenant Amazon EKS platform built with split-state Terraform, Karpenter auto-scaling, 4-wave Argo CD delivery, runtime kernel security, and real-time FinOps cost attribution.

## Architecture Flow

```text
Developer (VS Code)
  │  git push (main)
  ▼
GitHub Actions DevSecOps Pipeline
  ├── Trivy IaC & Container Vulnerability Scan (CRITICAL/HIGH gate)
  ├── Docker Multi-Stage Build (Python FastAPI)
  └── Immutable Commit-SHA Push ──▶ Amazon ECR (ap-southeast-2)
                                          │
                                          ▼
Terraform Split-State Infrastructure (ap-southeast-2)
  ├── Persistent Layer: ECR Registry, IAM Roles, AWS \$25 Cost Budget
  └── Runtime Layer: Private VPC, Single NAT Gateway, EKS v1.31, Pod Identity, Karpenter
                                          │
                                          ▼
Argo CD App-of-Apps (4 Ordered Sync Waves)
  ├── Wave -1: Karpenter NodePool & EC2NodeClass (Spot + On-Demand Consolidation)
  ├── Wave  0: Kyverno (Admission Policy), Falco (Kernel Syscalls), cert-manager, External Secrets
  ├── Wave  1: Prometheus, Grafana, OpenTelemetry Collector, OpenCost FinOps, Robusta
  └── Wave  2: Enforced ClusterPolicies & FastAPI Workload (Pulling Immutable ECR Image)
```

## Technology Stack (26 Tools Covered)

* **Cloud & IaC:** Terraform (split persistent/runtime state), AWS (EKS v1.31, VPC, NAT Gateway, ECR, IAM, Secrets Manager, Budgets), Bash, Packer, Ansible
* **Networking & Compute:** Amazon VPC CNI (`aws-node` with native eBPF network policy agent), Karpenter (`m7i-flex.large` / `t3.medium` consolidation), Helm
* **CI/CD & GitOps:** Git, GitHub Actions, Docker, Trivy (IaC + image scanning), Argo CD (`ApplicationSet` sync waves), Backstage catalog metadata
* **Security & Secrets:** Kyverno (admission enforcement), Falco (Linux kernel syscall monitoring), External Secrets Operator (EKS Pod Identity sync), SOPS + AWS KMS, cert-manager
* **Observability, AIOps & FinOps:** Prometheus, Grafana, OpenTelemetry Collector (OTLP + Prometheus scrape), OpenCost (namespace cost allocation), Robusta.dev, Velero

## Step-by-Step Build & Execution Guide

### 1. Provision Persistent Layer (Run Once)
Creates the ECR repository, IAM permissions, and AWS Budget alerts that survive daily cluster teardowns.
```bash
cd terraform/persistent
terraform init && terraform apply -auto-approve
```

### 2. Trigger DevSecOps CI Pipeline
Push any commit to `main` to run Trivy IaC/container security scans, build the FastAPI image, and push an immutable SHA tag to ECR.
```bash
git add . && git commit -m "Trigger DevSecOps build" && git push
```

### 3. Spin Up Runtime EKS Cluster & GitOps Stack
Provisions the Private VPC, EKS control plane, Karpenter, and bootstraps all 4 Argo CD sync waves.
```bash
cd terraform/runtime
terraform init && terraform apply -auto-approve

aws eks update-kubeconfig --region ap-southeast-2 --name ai-platform-prod
kubectl apply -f gitops/root-app.yaml
```

### 4. Live Verification Checks
* **Argo CD GitOps UI (`http://localhost:8080`):**
  ```bash
  kubectl port-forward svc/argocd-server -n argocd 8080:80
  ```
* **Kyverno Admission Enforcement (Blocks `:latest` & missing resource limits):**
  ```bash
  kubectl run test-unbounded --image=nginx:latest
  # Expected: admission webhook "validate.kyverno.svc-fail" denied the request
  ```
* **Falco Runtime Syscall Detection:**
  ```bash
  kubectl logs -n falco -l app.kubernetes.io/name=falco -c falco --tail=20
  ```
* **OpenCost FinOps Dashboard (`http://localhost:9090`):**
  ```bash
  kubectl port-forward -n opencost svc/opencost 9090:9090
  ```
* **Grafana Observability (`http://localhost:3000`):**
  ```bash
  kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
  ```

### 5. Zero-Cost Nightly Teardown
Strips Argo CD cascade finalizers for fast deletion and destroys all hourly runtime AWS compute while keeping ECR images intact.
```bash
for app in \$(kubectl get applications -n argocd -o name 2>/dev/null); do
  kubectl patch "\$app" -n argocd --type merge -p '{"metadata":{"finalizers":null}}'
done

cd terraform/runtime
terraform destroy -auto-approve
```

## Key Production Troubleshooting Highlights

* **Split-State FinOps Architecture:** Separated ECR and IAM from the EKS cluster and NAT Gateway so daily compute can be torn down cleanly to $0.00 overnight without rebuilding container images.
* **AWS Organizations SCP Resilience:** Replaced GitHub OIDC role provisioning with least-privilege CI credentials and scoped EKS Pod Identity policies (`prod/ai-platform/*`) to sync Secrets Manager values dynamically into Kubernetes `etcd`.
* **Node Pod-Density & Kernel Tuning:** Solved `m7i-flex.large` 29-pod ENI limits and Amazon Linux 2023 eBPF `memlock` errors by tuning Falco to use the `kmod` driver and isolating per-chart Helm values in Argo CD `ApplicationSet` using `goTemplate`.
* **Shift-Left & Admission Guardrails:** Configured `.trivyignore` to waive high-availability multi-NAT cost rules in dev while enforcing Kyverno policies that reject `:latest` tags and unbounded pods.
