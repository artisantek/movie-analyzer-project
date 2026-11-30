variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "cluster_oidc_issuer_url" {
  description = "OIDC issuer URL of the EKS cluster"
  type        = string
}

variable "region" {
  description = "AWS region"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where the AWS Load Balancer Controller operates"
  type        = string
}

variable "alb_controller_chart_version" {
  description = "Helm chart version for aws-load-balancer-controller"
  type        = string
  default     = "1.13.0"
}

variable "alb_controller_policy_version" {
  description = "AWS Load Balancer Controller release tag for the IAM policy JSON"
  type        = string
  default     = "v2.13.3"
}

variable "tags" {
  description = "Common tags"
  type        = map(string)
  default     = {}
}
