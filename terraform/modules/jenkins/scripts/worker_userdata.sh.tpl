#!/bin/bash
set -euxo pipefail

export DEBIAN_FRONTEND=noninteractive

# Wait for network / APT readiness (e.g., NAT route propagation)
for i in $(seq 1 30); do
  if apt-get update -y; then
    break
  fi
  if [ "$i" -eq 30 ]; then
    echo "apt-get update failed after 30 attempts" >&2
    exit 1
  fi
  sleep 10
done

# Install Java (JDK) & Maven
apt-get install -y openjdk-21-jdk maven

# Install Docker
apt-get install -y docker.io
systemctl enable --now docker
usermod -aG docker ubuntu

# Configure kernel limits required by SonarQube (Elasticsearch)
cat <<'EOF' >/etc/sysctl.d/99-sonarqube.conf
vm.max_map_count=524288
fs.file-max=131072
EOF
sysctl --system

# Run SonarQube if not running
if ! docker ps -a --format '{{.Names}}' | grep -q "^sonar$"; then
  docker run -d --name sonar -p 9000:9000 --restart always sonarqube:lts-community
fi

# Install Trivy
apt-get install -y wget apt-transport-https gnupg curl unzip
wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor | tee /usr/share/keyrings/trivy.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" | tee /etc/apt/sources.list.d/trivy.list
apt-get update -y
apt-get install -y trivy

# Install kubectl
curl -fsSL "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" -o /tmp/kubectl
install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
rm -f /tmp/kubectl

# Install AWS CLI
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "/tmp/awscliv2.zip"
unzip -q /tmp/awscliv2.zip -d /tmp
/tmp/aws/install
rm -rf /tmp/aws /tmp/awscliv2.zip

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
