# Production Blue-Green Pipelines

Centralized Jenkins pipelines for Blue-Green cutover, rollback, and cleanup in the `prod` namespace across `frontend`, `backend`, and `model`.

## Prerequisites
- **Shared Library**: Configure `sharedlibrary` (`https://github.com/artisantek/jenkins-sharedlibraries.git`, branch `movie-reviews`) under **Manage Jenkins > System > Global Pipeline Libraries**.
- **Credentials & Agent**: `githubCred` configured in Jenkins, running on an `agent` node with `kubectl`, `helm`, and `python3`.

---

## Jenkins Jobs (One-Time Setup)

Create two **Pipeline** jobs in Jenkins (**New Item > Pipeline** → **Definition**: `Pipeline script from SCM` → **SCM**: `Git` → **Repository URL**: `https://github.com/artisantek/movie-analyzer-project.git`, **Credentials**: `githubCred`, **Branch Specifier**: `*/master`, no automatic triggers, restricted via RBAC):

| Job | Script Path | Parameters | Purpose |
| :--- | :--- | :--- | :--- |
| **prod-cutover** | `jenkins/Jenkinsfile.prod-cutover` | `SERVICE` (`all` or service release), `ACTION` (`cutover` \| `rollback`) | Switches `activeSlot` (`Model` → `Backend` → `Frontend` when `all`), or runs `helm rollback`. |
| **prod-cleanup** | `jenkins/Jenkinsfile.prod-cleanup` | `SERVICE` (`all` or service release) | Scales the old inactive slot down to `replicas=0` after the bake window. |

---

## Release Flow

1. **Deploy Inactive Slot**: Merging to `master` builds and pushes the ECR image. Trigger `master` manually (**Build with Parameters** → `DEPLOY_TO_PROD = true` and `PROD_IMAGE = <tag or repo:tag>`) to deploy that exact image without rebuilding. The live slot stays untouched.
2. **Verify**: Confirm pods are `Ready` (`kubectl get pods -n prod`).
3. **Cutover**: Run `Jenkinsfile.prod-cutover` with `ACTION = cutover` to shift live traffic.
4. **Bake & Rollback**: Monitor for 30–60 minutes; if needed, re-run `Jenkinsfile.prod-cutover` with `ACTION = rollback`.
5. **Cleanup**: Run `Jenkinsfile.prod-cleanup` to scale down the previous slot.
