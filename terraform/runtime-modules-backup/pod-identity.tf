data "terraform_remote_state" "persistent" {
  backend = "local"
  config = {
    path = "${path.module}/../persistent/terraform.tfstate"
  }
}

locals {
  # Empty when the persistent layer was applied without a Velero bucket (e.g. SCP denies s3:CreateBucket).
  velero_bucket_name = try(data.terraform_remote_state.persistent.outputs.velero_bucket_name, "")
}

resource "random_id" "secret_suffix" {
  byte_length = 4
}

module "karpenter" {
  source  = "terraform-aws-modules/eks/aws//modules/karpenter"
  version = "~> 20.24"

  cluster_name                    = module.eks.cluster_name
  enable_v1_permissions           = true
  enable_pod_identity             = true
  create_pod_identity_association = true

  node_iam_role_additional_policies = {
    AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  }
}

module "aws_lb_controller_pod_identity" {
  source  = "terraform-aws-modules/eks-pod-identity/aws"
  version = "~> 1.4"

  name                            = "aws-load-balancer-controller"
  attach_aws_lb_controller_policy = true

  associations = {
    alb = {
      cluster_name    = module.eks.cluster_name
      namespace       = "kube-system"
      service_account = "aws-load-balancer-controller"
    }
  }
}

resource "aws_secretsmanager_secret" "app_secret" {
  name                    = "${var.cluster_name}/platform-db-secret-${random_id.secret_suffix.hex}"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "app_secret_val" {
  secret_id     = aws_secretsmanager_secret.app_secret.id
  secret_string = jsonencode({ username = "platform_admin", password = "ChangeMeProd2026!" })
}

module "external_secrets_pod_identity" {
  source  = "terraform-aws-modules/eks-pod-identity/aws"
  version = "~> 1.4"

  name                                  = "external-secrets"
  attach_external_secrets_policy        = true
  external_secrets_secrets_manager_arns = [aws_secretsmanager_secret.app_secret.arn]

  associations = {
    eso = {
      cluster_name    = module.eks.cluster_name
      namespace       = "external-secrets"
      service_account = "external-secrets"
    }
  }
}

module "velero_pod_identity" {
  source  = "terraform-aws-modules/eks-pod-identity/aws"
  version = "~> 1.4"

  count = local.velero_bucket_name != "" ? 1 : 0

  name                  = "velero-backup"
  attach_velero_policy  = true
  velero_s3_bucket_arns = ["arn:aws:s3:::${local.velero_bucket_name}/*"]

  associations = {
    velero = {
      cluster_name    = module.eks.cluster_name
      namespace       = "velero"
      service_account = "velero-server"
    }
  }
}
