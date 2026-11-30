variable "region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "A short name/prefix for all resources"
  type        = string
  default     = "movie"
}

variable "vpc_cidr" {
  description = "CIDR block for the main VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default = {
    Terraform   = "true"
    Environment = "dev"
  }
}

variable "jenkins_master_ami" {
  description = "Optional AMI ID override for Jenkins master EC2 instance (defaults to latest Ubuntu 24.04 LTS)"
  type        = string
  default     = null
}

variable "jenkins_worker_ami" {
  description = "Optional AMI ID override for Jenkins worker EC2 instance (defaults to latest Ubuntu 24.04 LTS)"
  type        = string
  default     = null
}

variable "jenkins_acm_cert_arn" {
  description = "Existing ACM certificate ARN for Jenkins ALB"
  type        = string
  default     = "arn:aws:acm:ap-south-1:070797855002:certificate/1b1ab1c4-6df7-402d-8a81-a2d700fd50ee"
}

variable "bastion_ami" {
  description = "Optional AMI ID override for the bastion host (defaults to latest Ubuntu 24.04 LTS)"
  type        = string
  default     = null
}

variable "bastion_ssh_key_name" {
  description = "Name of the EC2 KeyPair for SSH access to the bastion."
  type        = string
  default     = null
}

variable "db_name" {
  description = "Name of the database"
  type        = string
  default     = "moviereviews"
}

variable "bastion_ingress_cidrs" {
  description = "CIDR blocks allowed to SSH to the bastion host (leave empty to rely on AWS SSM Session Manager)"
  type        = list(string)
  default     = []
}

variable "eks_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public EKS API endpoint (restrict to your IP/32 in production)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "single_nat_gateway" {
  description = "Use a single NAT Gateway across all AZs to minimize cost in non-prod environments"
  type        = bool
  default     = true
}