data "aws_ami" "ubuntu_latest" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

module "networking" {
  source = "./modules/vpc"

  name                  = var.project_name
  vpc_cidr              = var.vpc_cidr
  az_count              = 2
  bastion_ingress_cidrs = var.bastion_ingress_cidrs
  single_nat_gateway    = var.single_nat_gateway
  tags                  = var.tags
}

module "eks" {
  source = "./modules/eks"

  cluster_name       = "${var.project_name}-eks"
  subnet_ids         = module.networking.private_subnet_ids
  eks_nodes_sg_id    = module.networking.eks_nodes_sg_id
  kubernetes_version = "1.35"
  node_instance_type = "t3.medium"
  admin_role_arns = {
    bastion       = module.bastion.role_arn
    jenkins_agent = module.jenkins.jenkins_agent_role_arn
  }
  ssh_key_name        = aws_key_pair.generated_key.key_name
  bastion_sg_id       = module.networking.bastion_sg_id
  jenkins_agent_sg_id = module.networking.jenkins_worker_sg_id
  public_access_cidrs = var.eks_public_access_cidrs

  tags = var.tags
}

module "eks_addons" {
  source = "./modules/eks_addons"

  cluster_name            = module.eks.cluster_name
  cluster_oidc_issuer_url = module.eks.cluster_oidc_issuer_url
  region                  = var.region
  vpc_id                  = module.networking.vpc_id
  tags                    = var.tags

  depends_on = [module.eks]
}

module "rds" {
  source = "./modules/rds"

  db_name    = var.db_name
  vpc_id     = module.networking.vpc_id
  subnet_ids = module.networking.data_subnet_ids
  db_sg_id   = module.networking.rds_sg_id
  tags       = var.tags
}

module "jenkins" {
  source = "./modules/jenkins"

  vpc_id             = module.networking.vpc_id
  public_subnet_ids  = module.networking.public_subnet_ids
  private_subnet_ids = module.networking.private_subnet_ids
  alb_sg_id          = module.networking.alb_jenkins_sg_id
  master_sg_id       = module.networking.jenkins_master_sg_id
  worker_sg_id       = module.networking.jenkins_worker_sg_id
  alb_sonar_sg_id    = module.networking.alb_sonar_sg_id
  ssh_key_name       = aws_key_pair.generated_key.key_name

  master_ami_id   = coalesce(var.jenkins_master_ami, data.aws_ami.ubuntu_latest.id)
  worker_ami_id   = coalesce(var.jenkins_worker_ami, data.aws_ami.ubuntu_latest.id)
  certificate_arn = var.jenkins_acm_cert_arn
  eks_policy_arn  = module.networking.eks_read_only_policy_arn
  region          = var.region
  cluster_name    = "${var.project_name}-eks"

  tags = var.tags
}

module "bastion" {
  source = "./modules/bastion"

  subnet_id     = element(module.networking.public_subnet_ids, 0)
  sg_id         = module.networking.bastion_sg_id
  ami_id        = coalesce(var.bastion_ami, data.aws_ami.ubuntu_latest.id)
  instance_type = "t2.micro"
  ssh_key_name  = coalesce(var.bastion_ssh_key_name, aws_key_pair.generated_key.key_name)
  region        = var.region
  cluster_name  = "${var.project_name}-eks"

  tags = var.tags
}

resource "tls_private_key" "generated_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "generated_key" {
  key_name   = "${var.project_name}-ssh-key"
  public_key = tls_private_key.generated_key.public_key_openssh
}

resource "local_file" "ssh_private_key" {
  content         = tls_private_key.generated_key.private_key_pem
  filename        = "${path.module}/tf-generated-key.pem"
  file_permission = "0400"
}
