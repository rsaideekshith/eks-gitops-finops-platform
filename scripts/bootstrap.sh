#!/usr/bin/env bash
set -euo pipefail

echo "Step 1: Provisioning Persistent Layer (ECR, S3, GitHub OIDC, Budget)..."
cd "$(dirname "$0")/../terraform/persistent"
terraform init && terraform apply -auto-approve

echo "Step 2: Provisioning Runtime Layer (Private VPC, NAT GW, EKS, Karpenter, Argo CD)..."
cd ../runtime
terraform init && terraform apply -auto-approve

echo "Step 3: Updating kubeconfig for ap-southeast-2..."
aws eks update-kubeconfig --region ap-southeast-2 --name ai-platform-prod

echo "Step 4: Applying Karpenter EC2NodeClass & Spot Consolidation NodePool..."
cd ../..
kubectl apply -f karpenter/

echo "Step 5: Bootstrapping Argo CD GitOps Root App & Sync Waves..."
kubectl apply -f gitops/root-app.yaml
kubectl apply -f gitops/wave-0-security.yaml
kubectl apply -f gitops/wave-1-observability.yaml

echo "Bootstrap complete! Run 'kubectl get pods -A' to watch Argo CD and Karpenter spin up."
