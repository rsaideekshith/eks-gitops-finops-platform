packer {
  required_plugins {
    amazon = {
      version = ">= 1.2.8"
      source  = "https://github.com"
    }
  }
}

source "amazon-ebs" "eks_hardened_arm64" {
  ami_name      = "eks-hardened-al2023-arm64-{{timestamp}}"
  instance_type = "t4g.medium"
  region        = "ap-southeast-2"
  source_ami_filter {
    filters = {
      name                = "amazon-eks-node-al2023-arm64-standard-1.31-*"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
    }
    most_recent = true
    owners      = ["602401143452"]
  }
  ssh_username = "ec2-user"
}

build {
  sources = ["source.amazon-ebs.eks_hardened_arm64"]
  provisioner "ansible" {
    playbook_file = "./ansible-hardening.yml"
  }
}
