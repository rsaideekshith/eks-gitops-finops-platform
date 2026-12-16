output "cluster_name" {
  value = module.eks.cluster_name
}

output "karpenter_node_iam_role_name" {
  value = module.karpenter.node_iam_role_name
}

output "secrets_manager_name" {
  value = aws_secretsmanager_secret.app_secret.name
}

output "configure_kubectl" {
  value = "aws eks update-kubeconfig --region ${var.region} --name ${module.eks.cluster_name}"
}
