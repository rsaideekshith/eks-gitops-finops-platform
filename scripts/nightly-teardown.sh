#!/usr/bin/env bash
set -euo pipefail

echo "1. Deleting Ingresses & LoadBalancers to prevent orphan ALBs..."
kubectl delete ingress --all -A --ignore-not-found
kubectl delete svc --all-namespaces --field-selector spec.type=LoadBalancer --ignore-not-found

echo "2. Deleting Argo CD apps & Karpenter NodePools..."
kubectl delete application --all -n argocd --ignore-not-found
kubectl delete applicationset --all -n argocd --ignore-not-found
kubectl delete nodepool --all --ignore-not-found

echo "3. Waiting 60s for AWS ALB and Karpenter EC2 Spot nodes to terminate..."
sleep 60

echo "4. Destroying ONLY terraform/runtime (VPC, NAT GW, EKS)..."
cd "$(dirname "$0")/../terraform/runtime"
terraform destroy -auto-approve
echo "Runtime teardown complete! Persistent ECR & S3 backups remain intact."
