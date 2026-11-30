############################################
# AWS Load Balancer Controller (EKS Addon)
############################################

data "tls_certificate" "oidc_thumbprint" {
  url = var.cluster_oidc_issuer_url
}

resource "aws_iam_openid_connect_provider" "oidc" {
  url = var.cluster_oidc_issuer_url

  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.oidc_thumbprint.certificates[0].sha1_fingerprint]

  tags = var.tags
}

data "http" "alb_policy" {
  url = "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/${var.alb_controller_policy_version}/docs/install/iam_policy.json"
}

resource "aws_iam_policy" "alb_controller" {
  name   = "${var.cluster_name}-alb-controller-policy"
  policy = data.http.alb_policy.response_body

  tags = var.tags
}

resource "aws_iam_role" "alb_sa_role" {
  name = "${var.cluster_name}-alb-sa-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect = "Allow",
      Principal = {
        Federated = aws_iam_openid_connect_provider.oidc.arn
      },
      Action = "sts:AssumeRoleWithWebIdentity",
      Condition = {
        StringEquals = {
          "${replace(var.cluster_oidc_issuer_url, "https://", "")}:sub" : "system:serviceaccount:kube-system:aws-load-balancer-controller"
        }
      }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "alb_attach" {
  role       = aws_iam_role.alb_sa_role.name
  policy_arn = aws_iam_policy.alb_controller.arn
}

############################################
# Kubernetes SA & Helm chart
############################################

resource "kubernetes_service_account" "alb_controller_sa" {
  metadata {
    name      = "aws-load-balancer-controller"
    namespace = "kube-system"
    annotations = {
      "eks.amazonaws.com/role-arn" = aws_iam_role.alb_sa_role.arn
    }
  }
}

resource "helm_release" "alb_controller" {
  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = var.alb_controller_chart_version
  namespace  = "kube-system"

  values = [yamlencode({
    region      = var.region
    vpcId       = var.vpc_id
    clusterName = var.cluster_name
    serviceAccount = {
      create = false
      name   = kubernetes_service_account.alb_controller_sa.metadata[0].name
    }
  })]

  depends_on = [
    kubernetes_service_account.alb_controller_sa,
    aws_iam_role_policy_attachment.alb_attach,
  ]
}
