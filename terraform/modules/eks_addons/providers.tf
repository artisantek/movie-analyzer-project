terraform {
  required_providers {
    aws        = { source = "hashicorp/aws" }
    kubernetes = { source = "hashicorp/kubernetes" }
    helm       = { source = "hashicorp/helm" }
    tls        = { source = "hashicorp/tls" }
    http       = { source = "hashicorp/http" }
  }
}
