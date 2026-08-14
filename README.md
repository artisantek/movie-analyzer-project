# Movie Analyzer Application DevOps Project

This repository contains the infrastructure configuration files and documentation for the **Movie Analyzer** project. The project demonstrates an end-to-end Continuous Integration and Continuous Deployment (CI/CD) pipeline for a full-stack microservices application using Terraform, Jenkins, Helm, AWS EKS, and AWS RDS.

## 🏗️ Architecture Overview

The application is split into three microservices that connect to an AWS RDS PostgreSQL database.

<img src="docs/movie-analyzer-rds-dark.png" alt="Movie Analyzer Architecture" width="1000"/>

### Application Repositories
The application code, Dockerfiles, and Helm charts are maintained in their respective separate repositories:
- 🎨 **Frontend (React)**: [project-movie-analyzer-frontend](https://github.com/artisantek/project-movie-analyzer-frontend)
- ⚙️ **Backend (Spring Boot)**: [project-movie-analyzer-backend](https://github.com/artisantek/project-movie-analyzer-backend)
- 🤖 **Model (Python/Flask)**: [project-movie-analyzer-model](https://github.com/artisantek/project-movie-analyzer-model)

---

## ☁️ Infrastructure Provisioning (Terraform)

Terraform automates the creation and management of your AWS infrastructure (EKS, Jenkins Master, Jenkins Agent, Bastion, Networking, and RDS).

1. Ensure you have your AWS CLI credentials configured locally.
2. Navigate to the `terraform/` folder.
3. Apply the infrastructure:
   ```bash
   cd terraform
   terraform init
   terraform plan
   terraform apply -auto-approve
   ```
*(Note: Ensure the respective Terraform modules in `main.tf` are enabled or disabled depending on whether you are provisioning from scratch.)*

---

## 🗄️ AWS RDS Database Setup

This project uses **AWS RDS PostgreSQL 15.x** for production-grade persistence.

### 1. Database Configuration
If provisioned manually or via Terraform, ensure:
- Instance identifier: `movie-analyzer-db`
- Master username: `postgres`
- Initial database name: `moviereviews`
- Port: `5432`

### 2. Initialize Database Schema
Once your RDS instance is created, get the endpoint (e.g., `movie-analyzer-db.xxxxx.region.rds.amazonaws.com`) and run the initialization script provided in this repository.

```bash
# Connect using psql
psql -h YOUR_RDS_ENDPOINT -U postgres -d moviereviews

# Run the initialization script
\i database_scripts/init.sql
```

---

## 🚀 Jenkins CI/CD Setup

Jenkins manages the Multibranch Pipelines for all three microservices. It automates testing, security scanning (Trivy/SonarQube), Docker builds, and Helm deployments to `dev`, `qa`, and `prod` namespaces.

### 1. Credentials
Navigate to **Manage Jenkins** > **Credentials** to add:
- `githubCred`: Username with Password (contains GitHub username and Git Token)
- `sonarToken`: Secret text (contains SonarQube Token)

### 2. Required Plugins
Ensure the following plugins are installed via **Manage Jenkins** > **Plugins**:
- **SonarQube Scanner**
- **GitHub Branch Source**
- **Multibranch Scan Webhook Trigger**

### 3. SonarQube Scanner Configuration
- Navigate to **Manage Jenkins** > **Tools**.
- Under **SonarQube Scanner**, add an installation named `sonar-scanner` and select **Install Automatically**.
- Under **Manage Jenkins** > **System**, configure **SonarQube Servers**:
  - Name: `sonar-server`
  - URL: `http://<jenkins-agent-public-url>:9000`
  - Token: `sonarToken`

### 4. Multibranch Pipeline Jobs
Create two separate **Multibranch Pipeline** jobs for *each* microservice repository:

**PR Pipeline (Quality Gate)**:
- Branch Sources > GitHub (Discover Pull Requests: *Merging the PR with the target*)
- Build Configuration > Script Path: `Jenkinsfile.pr`
- Trigger: Configure Multibranch Webhook (e.g., `token=pr-trigger`)

**Deployment Pipeline**:
- Branch Sources > GitHub (Discover Branches)
- Build Configuration > Script Path: `Jenkinsfile`
- Trigger: Configure Multibranch Webhook (e.g., `token=deploy-trigger`)

### 5. Webhooks
In each GitHub repository, set up webhooks pointing to your Jenkins server:
`http://<jenkins-public-url>/multibranch-webhook-trigger/invoke?token=<your-token>`
