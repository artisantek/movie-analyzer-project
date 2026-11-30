variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "subnet_ids" {
  description = "List of private subnet IDs for the cluster and node groups"
  type        = list(string)
}

variable "eks_nodes_sg_id" {
  description = "Security group ID to associate with worker nodes"
  type        = string
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version"
  type        = string
  default     = "1.35"
}

variable "node_instance_type" {
  description = "EC2 instance type for node group"
  type        = string
  default     = "t3.medium"
}

variable "desired_capacity" {
  description = "Desired node count"
  type        = number
  default     = 2
}

variable "admin_role_arns" {
  description = "Map of logical names to IAM role ARNs to grant EKS cluster admin access (keys must be statically known at plan time)"
  type        = map(string)
  default     = {}
}

variable "ssh_key_name" {
  description = "Name of the SSH key pair to associate with EKS nodes for SSH access. If not provided, key-based SSH is disabled."
  type        = string
  default     = null
}

variable "bastion_sg_id" {
  description = "Security group ID of the bastion host to allow EKS API access."
  type        = string
}

variable "jenkins_agent_sg_id" {
  description = "Security group ID of the Jenkins agent to allow EKS API access."
  type        = string
}

variable "public_access_cidrs" {
  description = "List of CIDR blocks allowed to access the EKS public API endpoint."
  type        = list(string)
  default     = ["0.0.0.0/0"]
} 