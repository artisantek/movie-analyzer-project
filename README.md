# Movie Analyzer Application DevOps Project

This repository contains the infrastructure configuration files, centralized production release pipelines, and documentation for the **Movie Analyzer** project. The project demonstrates an end-to-end Continuous Integration and Continuous Deployment (CI/CD) pipeline for a full-stack microservices application using Terraform, Jenkins, Helm, AWS EKS, and AWS RDS.

## 🏗️ Architecture Overview

The application is split into three microservices that connect to an AWS RDS PostgreSQL database.

<img src="docs/movie-analyzer-rds-dark.png" alt="Movie Analyzer Architecture" width="1000"/>

### Repositories
- 🎨 **Frontend (React)**: [project-movie-analyzer-frontend](https://github.com/artisantek/project-movie-analyzer-frontend)
- ⚙️ **Backend (Spring Boot)**: [project-movie-analyzer-backend](https://github.com/artisantek/project-movie-analyzer-backend)
- 🤖 **Model (Python/Flask)**: [project-movie-analyzer-model](https://github.com/artisantek/project-movie-analyzer-model)
- 📚 **Jenkins Shared Library (`movie-reviews` branch)**: [jenkins-sharedlibraries](https://github.com/artisantek/jenkins-sharedlibraries)

---

## ☁️ Infrastructure Provisioning (Terraform)

Terraform provisions the VPC, NAT Gateway, Bastion host, Jenkins Master & Worker (with SonarQube, Docker, Trivy, `kubectl`, `helm`, AWS CLI), EKS (`1.35` with EKS Access Entries), `eks_addons` (AWS Load Balancer Controller), and RDS PostgreSQL (`15.x`).

1. Ensure you have your AWS CLI credentials configured locally.
2. Navigate to the `terraform/` folder and apply:
   ```bash
   cd terraform
   terraform init
   terraform plan
   terraform apply -auto-approve
   ```
3. **Accessing the Bastion / Jenkins instances**:
   - By default, Bastion SSH (`bastion_ingress_cidrs`) is locked down (`[]`). Connect using **AWS SSM Session Manager** (enabled on Bastion, Jenkins Master, and Jenkins Worker), and switch to the `ubuntu` user for preconfigured `kubectl`:
     ```bash
     sudo su - ubuntu
     kubectl get nodes
     ```
   - To enable SSH from your IP instead, pass `-var='bastion_ingress_cidrs=["<YOUR_IP>/32"]'`.
4. **Cost / Environment Options**:
   - `single_nat_gateway` defaults to `true` for dev cost savings (set `false` for per-AZ NAT HA).
   - `eks_public_access_cidrs` defaults to `["0.0.0.0/0"]` so Terraform's `helm`/`kubernetes` providers can reach the EKS API during `apply`; restrict it to your IP `/32` when not applying remotely.

---

## 🗄️ AWS RDS Database Setup

This project uses **AWS RDS PostgreSQL 15.x**.

### 1. Database Configuration
Provisioned via Terraform (`modules/rds`):
- Instance identifier: `moviereviews-instance` (`${var.db_name}-instance`)
- Master username: `postgres`
- Initial database name: `moviereviews`
- Port: `5432`

### 2. Initialize Database Schema
From the Bastion host, connect using the `rds_endpoint` Terraform output and run `database_scripts/init.sql` (which creates `movieuser` and the `moviereviews`, `moviereviews_dev`, and `moviereviews_staging` databases):

```bash
psql -h YOUR_RDS_ENDPOINT -U postgres -d moviereviews
\i database_scripts/init.sql
```

---

## 🚀 Jenkins CI/CD Setup

Jenkins manages the Multibranch Pipelines for all three microservices across `dev`, `staging`, and `prod` namespaces (with Blue-Green deployments in `prod`).

### 1. Credentials
Navigate to **Manage Jenkins** > **Credentials** to add:
- `githubCred`: Username with Password (GitHub username and PAT)
- `sonarToken`: Secret text (SonarQube Token)
- `jenkins-worker-ssh` *(or similar ID)*: SSH Username with private key (`Username`: `ubuntu`, `Private Key`: contents of `terraform/tf-generated-key.pem`)

### 2. Required Plugins
Ensure the following plugins are installed via **Manage Jenkins** > **Plugins**:
- **SonarQube Scanner**
- **GitHub Branch Source**
- **Multibranch Scan Webhook Trigger**
- **SSH Build Agents**

### 3. Add Jenkins Worker Node (Agent)
All pipelines target `agent { label 'agent' }`. Add the `jenkins-worker` EC2 instance under **Manage Jenkins** > **Nodes** > **New Node**:
- **Name**: `jenkins-worker` (Permanent Agent)
- **Remote root directory**: `/home/ubuntu/jenkins`
- **Labels**: `agent`
- **Usage**: Use this node as much as possible
- **Launch method**: Launch agents via SSH
  - **Host**: `<jenkins-worker-private-ip>`
  - **Credentials**: `ubuntu` (`jenkins-worker-ssh` created above)
  - **Host Key Verification Strategy**: Non verifying Verification Strategy *(or Manually trusted key)*

### 4. Global Pipeline Shared Library
Under **Manage Jenkins** > **System** > **Global Pipeline Libraries**, add:
- **Name**: `sharedlibrary`
- **Default version**: `movie-reviews`
- **Retrieval method**: Modern SCM → Git → `https://github.com/artisantek/jenkins-sharedlibraries.git`

### 5. SonarQube Scanner & Webhook Configuration
- Under **Manage Jenkins** > **Tools** > **SonarQube Scanner**, add an installation named `sonar-scanner` (**Install Automatically**).
- Under **Manage Jenkins** > **System** > **SonarQube Servers**:
  - Name: `sonar-server`
  - URL: `https://<sonarqube_alb_dns_name>` (or `https://<your-sonar-domain>` — include `https://`)
  - Token: `sonarToken`
- In SonarQube under **Administration** > **Configuration** > **Webhooks**, create a webhook (required for `waitForQualityGate` in `Jenkinsfile.pr`):
  - Name: `jenkins`
  - URL: `https://<jenkins-domain-or-alb-url>/sonarqube-webhook/`

### 6. Multibranch Pipeline Jobs (Per Microservice)
Create two **Multibranch Pipeline** jobs for *each* microservice repository:

**PR Pipeline (Quality Gate)**:
- **Branch Sources > GitHub > Behaviors**:
  - **Remove (`×`)**: `Discover branches`
  - **Keep**: `Discover pull requests from origin` → Strategy: `Merging the pull request with the current target branch revision`
  - **Remove (`×`)**: `Discover pull requests from forks` *(unless external fork PRs are needed)*
- **Build Configuration > Script Path**: `Jenkinsfile.pr`
- **Trigger**: Multibranch Webhook (e.g., `token=pr-trigger`)

**Deployment Pipeline**:
- **Branch Sources > GitHub > Behaviors**:
  - **Keep**: `Discover branches` → Strategy: `All branches` *(avoids hiding `dev`/`staging` when they have open PRs)*
  - **Remove (`×`)**: `Discover pull requests from origin`
  - **Remove (`×`)**: `Discover pull requests from forks`
  - **Add**: `Filter by name (with regular expression)` → `^(dev|staging|master)$`
- **Build Configuration > Script Path**: `Jenkinsfile`
- **Trigger**: Multibranch Webhook (e.g., `token=deploy-trigger`)

### 7. Production Blue-Green Jobs (One-Time Setup)
In `prod`, deployments use Blue-Green (`blue`/`green` slots in `helm/values/PROD.yaml`). See [jenkins/README.md](jenkins/README.md) for the release runbook:

1. **Deploy Inactive Slot (Manual)**: Merging to `master` automatically builds and pushes the release image tag to ECR without deploying to `prod`. To deploy that image to the inactive slot, open the microservice's Deployment Pipeline → `master` → **Build with Parameters** → check `DEPLOY_TO_PROD = true` and enter `PROD_IMAGE` (either the ECR tag like `master-abc1234-5` or full `repo:tag`; if left blank, it builds and deploys the current commit).
2. **Prod Cutover / Rollback Job**:
   - **New Item** → Name: `prod-cutover` → Type: **Pipeline**
   - **Pipeline > Definition**: `Pipeline script from SCM` → **SCM**: `Git`
   - **Repository URL**: `https://github.com/artisantek/movie-analyzer-project.git` (Credentials: `githubCred`)
   - **Branch Specifier**: `*/master`
   - **Script Path**: `jenkins/Jenkinsfile.prod-cutover`
   - *(Leave build triggers unchecked — manual execution only, restricted via Jenkins RBAC)*
3. **Prod Cleanup Job**:
   - **New Item** → Name: `prod-cleanup` → Type: **Pipeline**
   - Same Git settings (`https://github.com/artisantek/movie-analyzer-project.git`, Credentials: `githubCred`, Branch: `*/master`)
   - **Script Path**: `jenkins/Jenkinsfile.prod-cleanup`

### 8. Webhooks
In each microservice GitHub repository, point webhooks to your Jenkins ALB URL:
`https://<jenkins-domain-or-alb-url>/multibranch-webhook-trigger/invoke?token=<your-token>`
