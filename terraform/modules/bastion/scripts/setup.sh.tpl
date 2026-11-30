#!/bin/bash
set -euxo pipefail

export DEBIAN_FRONTEND=noninteractive

apt-get update -y
apt-get install -y unzip curl postgresql-client

# Install AWS CLI
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "/tmp/awscliv2.zip"
unzip -q /tmp/awscliv2.zip -d /tmp
/tmp/aws/install
rm -rf /tmp/aws /tmp/awscliv2.zip

# Install kubectl
curl -fsSL "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" -o /tmp/kubectl
install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
rm -f /tmp/kubectl

# Install Helm
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Configure kubectl for the ubuntu user once the EKS cluster finishes creating
nohup bash -c '
  for i in $(seq 1 60); do
    if su - ubuntu -c "aws eks update-kubeconfig --region ${region} --name ${cluster_name}" >/dev/null 2>&1; then
      exit 0
    fi
    sleep 30
  done
  echo "Timed out waiting for EKS cluster ${cluster_name}" >&2
' >/var/log/eks-kubeconfig-sync.log 2>&1 &
