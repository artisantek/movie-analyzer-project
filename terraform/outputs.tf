output "vpc_id" {
  value       = module.networking.vpc_id
  description = "ID of the VPC"
}

output "public_subnet_ids" {
  value       = module.networking.public_subnet_ids
  description = "Public subnet IDs"
}

output "private_subnet_ids" {
  value       = module.networking.private_subnet_ids
  description = "Private subnet IDs"
}

output "data_subnet_ids" {
  value       = module.networking.data_subnet_ids
  description = "Data subnet IDs"
}

output "bastion_public_ip" {
  value       = module.bastion.public_ip
  description = "Public IP address of the bastion host"
}

output "jenkins_alb_dns_name" {
  value       = module.jenkins.alb_dns_name
  description = "DNS name of the Jenkins ALB"
}

output "sonarqube_alb_dns_name" {
  value       = module.jenkins.sonarqube_alb_dns_name
  description = "DNS name of the SonarQube ALB"
}

output "rds_endpoint" {
  value       = module.rds.db_endpoint
  description = "RDS PostgreSQL endpoint"
}

output "eks_cluster_name" {
  value       = module.eks.cluster_name
  description = "EKS cluster name"
}

output "eks_cluster_endpoint" {
  value       = module.eks.cluster_endpoint
  description = "EKS cluster API endpoint"
}
