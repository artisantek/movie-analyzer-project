# Production Blue-Green Release Pipelines

Centralized Jenkins pipelines for managing Blue-Green cutover, rollback, and cleanup in the `prod` namespace across all three microservices (`movie-analyzer-frontend`, `movie-analyzer-backend`, `movie-analyzer-model`).

## Prerequisites
- **Global Pipeline Library**: Configure `sharedlibrary` in **Manage Jenkins > System > Global Pipeline Libraries** pointing to `https://github.com/artisantek/jenkins-sharedlibraries.git` (`movie-reviews` branch).
- **Credentials**: `githubCred` configured in Jenkins for checking out the service repositories (`master` branch).
- **Jenkins Agent**: Label `agent` with `kubectl`, `helm`, and `python3` configured against the EKS cluster.

---

## Jenkins Job Setup (One-Time)

Create two standalone **Pipeline** jobs in Jenkins (restrict both to release leads via Jenkins RBAC):

### 1. Prod Cutover / Rollback Job
- **Definition**: Pipeline script from SCM (Git)
- **Repository URL**: `https://github.com/artisantek/movie-analyzer-project.git`
- **Branch Specifier**: `*/master`
- **Script Path**: `jenkins/Jenkinsfile.prod-cutover`

**Parameters:**
- `SERVICE`: `all` | `movie-analyzer-frontend` | `movie-analyzer-backend` | `movie-analyzer-model`
- `ACTION`:
  - `cutover`: Validates the inactive slot has a deployed `imageTag` and `replicas > 0`, then flips `blueGreen.activeSlot` to shift live traffic (when `all` is selected, executes in `Model` → `Backend` → `Frontend` order).
  - `rollback`: Runs `helm rollback <release> -n prod --wait` to revert to the previous Helm revision.

### 2. Prod Cleanup Job
- **Definition**: Pipeline script from SCM (Git)
- **Repository URL**: `https://github.com/artisantek/movie-analyzer-project.git`
- **Branch Specifier**: `*/master`
- **Script Path**: `jenkins/Jenkinsfile.prod-cleanup`

**Parameters:**
- `SERVICE`: `all` | `movie-analyzer-frontend` | `movie-analyzer-backend` | `movie-analyzer-model`
  - Scales the inactive slot down to `replicas=0` (keeping `activeSlot` and image tags intact).

---

## Standard Production Release Workflow

1. **Deploy Inactive Slot** *(service Multibranch job on `master`)*:
   - Merging to `master` builds and pushes the image to ECR without touching `prod`.
   - Trigger the service's `master` pipeline manually via **Build with Parameters** with `DEPLOY_TO_PROD = true`.
   - This deploys the new image to the inactive slot (`blue` or `green`) while the live slot continues serving 100% of traffic.
2. **Verify**:
   - Check pod readiness (`kubectl get pods -n prod`) and internal slot Services (`<svc>-blue` / `<svc>-green`).
3. **Cutover** *(`Jenkinsfile.prod-cutover`)*:
   - Run with `ACTION = cutover` and `SERVICE = all` (or the specific service) to flip traffic (`frontend` ALB `100/0` weights, `backend`/`model` active Service selectors).
4. **Bake Window & Rollback**:
   - Monitor logs/metrics for 30–60 minutes while the previous slot remains warm.
   - If issues appear, run `Jenkinsfile.prod-cutover` with `ACTION = rollback`.
5. **Cleanup** *(`Jenkinsfile.prod-cleanup`)*:
   - After the bake window passes cleanly, run cleanup to scale the old inactive slot to `replicas=0`.
