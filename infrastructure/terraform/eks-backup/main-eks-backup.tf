# Local variables
locals {
  name            = var.cluster_name
  region          = var.aws_region
  
  vpc_cidr        = var.vpc_cidr
  azs             = var.availability_zones
  
  public_subnets  = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 8, k)]
  private_subnets = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 8, k + 10)]
  intra_subnets   = [for k, v in local.azs : cidrsubnet(local.vpc_cidr, 8, k + 20)]

  tags = merge(
    var.tags,
    {
      Environment = var.environment
      Project     = "SupportBro"
    }
  )
}

################################################################################
# VPC Module - COMMENTED OUT (Using VPC from main-ec2.tf)
################################################################################

# module "vpc" {
#   source  = "terraform-aws-modules/vpc/aws"
#   version = "~> 5.0"
#
#   name = "${local.name}-vpc"
#   cidr = local.vpc_cidr
#
#   azs             = local.azs
#   private_subnets = local.private_subnets
#   public_subnets  = local.public_subnets
#   intra_subnets   = local.intra_subnets
#
#   enable_nat_gateway   = true
#   single_nat_gateway   = false
#   enable_dns_hostnames = true
#   enable_dns_support   = true
#
#   # Kubernetes tags
#   public_subnet_tags = {
#     "kubernetes.io/role/elb"                    = 1
#     "kubernetes.io/cluster/${local.name}"       = "shared"
#   }
#
#   private_subnet_tags = {
#     "kubernetes.io/role/internal-elb"           = 1
#     "kubernetes.io/cluster/${local.name}"       = "shared"
#   }
#
#   tags = local.tags
# }

################################################################################
# EKS Module - COMMENTED OUT (Use main-ec2.tf for EC2 deployment)
################################################################################

# Uncomment this section if you want to use EKS in the future
# For now, we're using EC2-based deployment with Puppet & Nagios

# module "eks" {
#   source  = "terraform-aws-modules/eks/aws"
#   version = "~> 19.0"
#
#   cluster_name    = local.name
#   cluster_version = var.cluster_version
#
#   cluster_endpoint_public_access  = true
#   cluster_endpoint_private_access = true
#
#   cluster_addons = {
#     coredns = {
#       most_recent = true
#     }
#     kube-proxy = {
#       most_recent = true
#     }
#     vpc-cni = {
#       most_recent = true
#     }
#     aws-ebs-csi-driver = {
#       most_recent = true
#     }
#   }
#
#   vpc_id                   = module.vpc.vpc_id
#   subnet_ids               = module.vpc.private_subnets
#   control_plane_subnet_ids = module.vpc.intra_subnets
#
#   # EKS Managed Node Group(s)
#   eks_managed_node_group_defaults = {
#     instance_types = var.node_instance_types
#     
#     attach_cluster_primary_security_group = true
#     
#     iam_role_additional_policies = {
#       AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
#     }
#   }
#
#   eks_managed_node_groups = {
#     # General purpose node group
#     general = {
#       name = "general-node-group"
#       
#       min_size     = var.node_group_min_size
#       max_size     = var.node_group_max_size
#       desired_size = var.node_group_desired_size
#
#       instance_types = var.node_instance_types
#       capacity_type  = "ON_DEMAND"
#
#       labels = {
#         role = "general"
#       }
#
#       tags = merge(
#         local.tags,
#         {
#           NodeGroup = "general"
#         }
#       )
#     }
#
#     # Monitoring node group
#     monitoring = {
#       name = "monitoring-node-group"
#       
#       min_size     = 1
#       max_size     = 3
#       desired_size = 2
#
#       instance_types = ["t3.large"]
#       capacity_type  = "ON_DEMAND"
#
#       labels = {
#         role = "monitoring"
#       }
#
#       taints = [{
#         key    = "monitoring"
#         value  = "true"
#         effect = "NoSchedule"
#       }]
#
#       tags = merge(
#         local.tags,
#         {
#           NodeGroup = "monitoring"
#         }
#       )
#     }
#   }
#
#   # aws-auth configmap
#   manage_aws_auth_configmap = true
#
#   tags = local.tags
# }

################################################################################
# RDS Module (for SQL database if needed) - COMMENTED OUT
################################################################################

# Uncomment if you need PostgreSQL RDS database
# For now, using MongoDB Atlas only

# module "rds" {
#   source  = "terraform-aws-modules/rds/aws"
#   version = "~> 6.0"
#
#   identifier = "${local.name}-db"
#
#   engine               = "postgres"
#   engine_version       = "15.4"
#   family               = "postgres15"
#   major_engine_version = "15"
#   instance_class       = var.db_instance_class
#
#   allocated_storage     = 50
#   max_allocated_storage = 100
#
#   db_name  = var.db_name
#   username = var.db_username
#   password = var.db_password
#   port     = 5432
#
#   multi_az               = true
#   db_subnet_group_name   = module.vpc.database_subnet_group_name
#   vpc_security_group_ids = [module.security_group_rds.security_group_id]
#
#   maintenance_window              = "Mon:00:00-Mon:03:00"
#   backup_window                   = "03:00-06:00"
#   enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]
#
#   backup_retention_period = 7
#   skip_final_snapshot     = true
#   deletion_protection     = false
#
#   performance_insights_enabled          = true
#   performance_insights_retention_period = 7
#
#   tags = local.tags
# }

################################################################################
# Security Groups - COMMENTED OUT (for EKS/RDS)
################################################################################

# module "security_group_rds" {
#   source  = "terraform-aws-modules/security-group/aws"
#   version = "~> 5.0"
#
#   name        = "${local.name}-rds-sg"
#   description = "Security group for RDS PostgreSQL"
#   vpc_id      = module.vpc.vpc_id
#
#   ingress_with_source_security_group_id = [
#     {
#       from_port                = 5432
#       to_port                  = 5432
#       protocol                 = "tcp"
#       description              = "PostgreSQL access from EKS"
#       source_security_group_id = module.eks.cluster_primary_security_group_id
#     },
#   ]
#
#   egress_rules = ["all-all"]
#
#   tags = local.tags
# }
#
# module "security_group_bastion" {
#   source  = "terraform-aws-modules/security-group/aws"
#   version = "~> 5.0"
#
#   name        = "${local.name}-bastion-sg"
#   description = "Security group for bastion/jump server"
#   vpc_id      = module.vpc.vpc_id
#
#   ingress_cidr_blocks = ["0.0.0.0/0"]
#   ingress_rules       = ["ssh-tcp"]
#   
#   egress_rules = ["all-all"]
#
#   tags = local.tags
# }

################################################################################
# EC2 Bastion/Jump Server - COMMENTED OUT (for EKS)
################################################################################

# resource "aws_instance" "bastion" {
#   ami                    = data.aws_ami.amazon_linux_2.id
#   instance_type          = "t3.micro"
#   subnet_id              = module.vpc.public_subnets[0]
#   vpc_security_group_ids = [module.security_group_bastion.security_group_id]
#   
#   key_name = aws_key_pair.bastion_key.key_name
#
#   iam_instance_profile = aws_iam_instance_profile.bastion_profile.name
#
#   user_data = <<-EOF
#               #!/bin/bash
#               yum update -y
#               yum install -y aws-cli kubectl
#               
#               # Install Puppet agent
#               rpm -Uvh https://yum.puppet.com/puppet7-release-el-7.noarch.rpm
#               yum install -y puppet-agent
#               
#               # Configure kubectl for EKS
#               aws eks update-kubeconfig --region ${var.aws_region} --name ${local.name}
#               EOF
#
#   tags = merge(
#     local.tags,
#     {
#       Name = "${local.name}-bastion"
#       Role = "bastion"
#     }
#   )
# }
#
# resource "aws_key_pair" "bastion_key" {
#   key_name   = "${local.name}-bastion-key"
#   public_key = file("~/.ssh/id_rsa.pub")  # Update with your SSH public key path
#
#   tags = local.tags
# }
#
# resource "aws_iam_instance_profile" "bastion_profile" {
#   name = "${local.name}-bastion-profile"
#   role = aws_iam_role.bastion_role.name
#
#   tags = local.tags
# }
#
# resource "aws_iam_role" "bastion_role" {
#   name = "${local.name}-bastion-role"
#
#   assume_role_policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Action = "sts:AssumeRole"
#         Effect = "Allow"
#         Principal = {
#           Service = "ec2.amazonaws.com"
#         }
#       }
#     ]
#   })
#
#   tags = local.tags
# }
#
# resource "aws_iam_role_policy_attachment" "bastion_eks_policy" {
#   role       = aws_iam_role.bastion_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
# }
#
# resource "aws_iam_role_policy_attachment" "bastion_ssm_policy" {
#   role       = aws_iam_role.bastion_role.name
#   policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
# }

################################################################################
# Data Sources
################################################################################

data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

data "aws_caller_identity" "current" {}
data "aws_availability_zones" "available" {}
