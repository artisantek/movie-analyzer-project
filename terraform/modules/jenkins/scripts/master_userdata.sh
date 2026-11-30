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

# Install prerequisites & Java 21
apt-get install -y ca-certificates curl wget gnupg fontconfig openjdk-21-jre

# Add Jenkins repository key & source
mkdir -p /etc/apt/keyrings
wget -O /etc/apt/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | tee /etc/apt/sources.list.d/jenkins.list > /dev/null

# Install and start Jenkins
apt-get update -y
apt-get install -y jenkins
systemctl enable --now jenkins
