# EKS Outputs - COMMENTED OUT (Use outputs-ec2.tf for EC2 deployment)

# output "cluster_id" {
#   description = "EKS cluster ID"
#   value       = module.eks.cluster_id
# }
#
# output "cluster_endpoint" {
#   description = "Endpoint for EKS control plane"
#   value       = module.eks.cluster_endpoint
# }
#
# output "cluster_name" {
#   description = "Kubernetes Cluster Name"
#   value       = module.eks.cluster_name
# }
#
# output "cluster_certificate_authority_data" {
#   description = "Base64 encoded certificate data required to communicate with the cluster"
#   value       = module.eks.cluster_certificate_authority_data
#   sensitive   = true
# }
#
# output "cluster_security_group_id" {
#   description = "Security group ID attached to the EKS cluster"
#   value       = module.eks.cluster_security_group_id
# }
#
# output "vpc_id" {
#   description = "The ID of the VPC"
#   value       = module.vpc.vpc_id
# }
#
# output "private_subnets" {
#   description = "List of IDs of private subnets"
#   value       = module.vpc.private_subnets
# }
#
# output "public_subnets" {
#   description = "List of IDs of public subnets"
#   value       = module.vpc.public_subnets
# }
#
# output "rds_endpoint" {
#   description = "RDS instance endpoint"
#   value       = module.rds.db_instance_endpoint
#   sensitive   = true
# }
#
# output "rds_database_name" {
#   description = "Name of the database"
#   value       = module.rds.db_instance_name
# }
#
# output "bastion_public_ip" {
#   description = "Public IP of bastion server"
#   value       = aws_instance.bastion.public_ip
# }
#
# output "bastion_instance_id" {
#   description = "Instance ID of bastion server"
#   value       = aws_instance.bastion.id
# }
#
# output "region" {
#   description = "AWS region"
#   value       = var.aws_region
# }
#
# output "configure_kubectl" {
#   description = "Configure kubectl command"
#   value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
# }
