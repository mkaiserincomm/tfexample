# Azure DevOps Pipeline Configuration

This document describes the Azure DevOps pipeline configuration for automated Terraform deployments.

## Pipeline Overview

The pipeline automates Terraform operations with the following behavior:

- **Non-main branches**: Runs `terraform plan` to preview changes
- **Main branch**: Runs `terraform apply` to deploy changes
- **PR merge gate**: PRs to `main` must have a successful `terraform plan` run
- **Peer review gate**: All PRs require at least one peer approval
- **CODEOWNERS gate**: PRs changing anything except `.tfvars` files require CODEOWNERS approval
- **Smart detection**: Only processes changed environments
- **Module changes**: Processes all environments when module code changes

## Pipeline Features

### 1. Change Detection

The pipeline automatically discovers and detects which environments have been modified:

- **Automatic Discovery**: Scans subfolders under `environments/` to find environment names
- If **any non-tfvars files** change (`.tf`, `.yml`, `.md`, `CODEOWNERS`) → processes **all** discovered environments
- If **only `.tfvars` files** change → processes only the specific environment(s) with changed tfvars
- **No code changes needed**: Adding new environment folders is automatically detected

This ensures infrastructure code changes are validated across all environments, while tfvars-only changes are scoped to affected environments.

### Stage 2: TerraformPlan

When code is pushed to any branch except `main`:

- Runs `terraform init`
- Runs `terraform plan` with the environment's tfvars
- **Automatically captures deployment context:**
  - Extracts git user from commit log (`git log -1 --pretty=format:'%an'`)
  - Passes `git_tag=plan` and `git_user={extracted name}` as Terraform variables
- Generates plan output in both text and JSON formats
- Publishes artifacts:
  - `tfplan-{environment}-{buildId}` - Full plan files
  - `plan-summary-{environment}` - Human-readable summary

### Stage 3: Terraform Apply (Main Branch)

When code is merged to `main`:

- Runs `terraform init`
- Runs `terraform apply -auto-approve`
- **Automatically captures and tags deployment:**
  - Extracts git user from commit log (`git log -1 --pretty=format:'%an'`)
  - Generates timestamped release tag: `release-{environment}-{YYYYMMDD-HHMMSS}`
  - Passes both as Terraform variables: `git_tag={release tag}` and `git_user={extracted name}`
  - These tags are merged into all resource tags for complete audit trail
- Captures full output logs
- Generates deployment summary with outputs
- Publishes artifacts:
  - `apply-summary-{environment}` - Deployment summary with outputs
  - `apply-log-{environment}` - Complete apply log
- Creates git release tags for rollback tracking

### 4. Matrix Strategy

The pipeline uses Azure DevOps matrix strategy to:

- Run multiple environments in parallel
- Efficient resource utilization
- Faster feedback on changes

### 5. Release Tagging and Rollback Tracking

When `terraform apply` completes successfully on the `main` branch, the pipeline automatically creates git tags for release tracking and rollback purposes:

**Tags created for each successful release:**

- **`release-{environment}-{YYYYMMDD-HHMMSS}`** - Immutable timestamped tag
  - Permanent record of each specific release
  - Full history: `git tag -l "release-example1-*"`
  - Use for detailed rollback to exact moment
  - Allows rollback to any tagged release

- **`env-{environment}`** - Permanent environment tag
  - Marks this specific release permanently
  - Points to exact commit deployed at that moment  
  - Allows a list of all releases for a given environment

- **`release-{environment}-latest`** - Current release pointer (moving)
  - Always points to the most recent deployment
  - Quick access: `git checkout env-example1-latest`
  - Previous release is rotated to `-previous`

- **`release-{environment}-previous`** - Previous release pointer (moving)
  - Always points to the immediately prior deployment
  - Easy one-step rollback: `git checkout env-example1-previous`

### 6. Deployment Tracking (git_tag and git_user)

The pipeline automatically captures deployment context by tagging all resources with git metadata:

**Captured Information:**
- **git-tag**: Release or plan identifier
  - Plan stage: `"plan"`
  - Apply stage: Timestamped release tag (e.g., `"release-example1-20260309-143022"`)
- **git-user**: Name of the git user who triggered the deployment
  - Extracted from: `git log -1 --pretty=format:'%an'`
  - Applied to all Azure resources (resource groups, AKS clusters, etc.)

**Benefits:**
- Complete audit trail of who deployed what
- Resources tagged with exact release version
- Enables cost tracking by deployer
- Facilitates troubleshooting and compliance audits

Example resource tags after deployment:
```
{
  "git-tag" = "release-example1-20260309-143022"
  "git-user" = "Alice Developer"
  "environment" = "production"
  "cost-center" = "engineering"
}
```

## Setup Instructions

### Prerequisites

1. Azure DevOps project
2. Azure subscription
3. Service principal with Contributor access to Azure subscription

### Step 1: Create Azure Service Connection

1. In Azure DevOps, go to **Project Settings** → **Service connections**
2. Create a new **Azure Resource Manager** service connection
3. Use **Service principal (automatic)** or **Service principal (manual)**
4. Name it (e.g., `azure-terraform-connection`)
5. Note the name for the next step

### Step 2: Create Azure Storage Account for Terraform State

Before configuring the pipeline, create an Azure Storage Account to store Terraform state:

```bash
# Set variables
RESOURCE_GROUP="terraform-state-rg"
STORAGE_ACCOUNT="tfstate<uniqueid>"  # Must be globally unique, 3-24 chars, lowercase/numbers only
CONTAINER_NAME="tfstate"
LOCATION="eastus"

# Create resource group
az group create --name $RESOURCE_GROUP --location $LOCATION

# Create storage account
az storage account create \
  --resource-group $RESOURCE_GROUP \
  --name $STORAGE_ACCOUNT \
  --sku Standard_LRS \
  --encryption-services blob \
  --https-only true \
  --min-tls-version TLS1_2

# Get storage account key
ACCOUNT_KEY=$(az storage account keys list \
  --resource-group $RESOURCE_GROUP \
  --account-name $STORAGE_ACCOUNT \
  --query '[0].value' -o tsv)

# Create blob container
az storage container create \
  --name $CONTAINER_NAME \
  --account-name $STORAGE_ACCOUNT \
  --account-key $ACCOUNT_KEY

echo "Storage Account: $STORAGE_ACCOUNT"
echo "Account Key: $ACCOUNT_KEY"
echo "Save these values for the next step!"
```

### Step 3: Configure Azure DevOps Variables and Secrets

The pipeline requires several variables and secrets. You must configure these in Azure DevOps.

**Option A: Pipeline Variables (Recommended for single pipeline)**

1. Go to your pipeline → **Edit** → **Variables** (top right)
2. Add the following variables:

| Variable Name | Value | Secret? | Example |
|---------------|-------|---------|---------|
| `AZURE_SERVICE_CONNECTION` | Your service connection name | No | `azure-terraform-connection` |
| `TF_STATE_STORAGE_ACCOUNT_NAME` | Storage account name | No | `tfstate12345` |
| `TF_STATE_RESOURCE_GROUP` | Resource group name | No | `terraform-state-rg` |
| `TF_STATE_CONTAINER_NAME` | Container name | No | `tfstate` |
| `TF_STATE_KEY_PREFIX` | Prefix for state file keys | No | `aks` |
| `TF_STATE_STORAGE_ACCOUNT_KEY` | Storage account access key | **Yes** ✓ | `<your-storage-key>` |

3. Click **OK** and **Save** after adding each variable
4. **IMPORTANT**: Mark `TF_STATE_STORAGE_ACCOUNT_KEY` as secret by checking "Keep this value secret"

**Option B: Variable Groups (Recommended for multiple pipelines)**

1. Go to **Pipelines** → **Library** → **+ Variable group**
2. Name: `terraform-variables`
3. Add the variables from the table above
4. **IMPORTANT**: Although the rest of these variables may be common to all pipelines, it is probable that `TF_STATE_KEY_PREFIX` is unique to this specific pipeline.  Keep this in mind and consider overriding it per pipeline.
5. **IMPORTANT**: Click the lock icon next to `TF_STATE_STORAGE_ACCOUNT_KEY` to mark it as secret
6. Click **Save**
7. In your pipeline YAML, add at the top (under `variables:`):
   ```yaml
   variables:
     - group: terraform-variables
     terraformVersion: '1.5.0'
   ```

**State File Key Naming Convention**

The pipeline automatically generates state file keys using the pattern:
```
{TF_STATE_KEY_PREFIX}-{environment_name}.tfstate
```

Examples:
- `example1` environment → `aks-example1.tfstate`
- `example2` environment → `aks-example2.tfstate`
- `production` environment → `aks-production.tfstate`

This ensures each environment has its own isolated state file.

### Step 4: Create Pipeline in Azure DevOps

1. Go to **Pipelines** → **Create Pipeline**
2. Select your repository
3. Choose **Existing Azure Pipelines YAML file**
4. Select `/azure-pipelines.yml`
5. Save and run

### Step 5: Verify Backend Configuration

The shared `environments/provider.tf` includes a backend configuration block:

```hcl
backend "azurerm" {}
```

The empty block allows the pipeline to provide backend configuration dynamically via command-line flags during `terraform init`. This means:
- No hardcoded credentials in code
- Each environment automatically gets its own state file
- Easy to manage multiple environments while reusing one shared Terraform stack

### Step 6: Create Environment (for Approvals)

1. Go to **Pipelines** → **Environments**
2. Create an environment named `terraform-azure`
3. Add approvals if desired for production deployments

### Step 7: Require Successful Plan Before Merge (Branch Policy)

To prevent merging into `main` without a successful plan:

1. Go to **Repos** → **Branches**
2. Find `main` → **...** → **Branch policies**
3. Under **Build validation**, click **+ Add build policy**
4. Select this pipeline (`azure-pipelines.yml`)
5. Set **Trigger** = `Automatic`
6. Set **Policy requirement** = `Required`
7. Save

This enforces that PRs targeting `main` cannot be completed unless the pipeline succeeds, which includes a successful Terraform plan.

### Step 8: Require PR Approvals (Peer + CODEOWNERS)

Configure these branch policies on `main` in **Repos** → **Branches** → `main` → **...** → **Branch policies**.

#### 8.1 Require at least one peer approval for all PRs

1. Under **Minimum number of reviewers**, set:
  - **Minimum number of reviewers** = `1`
  - **Allow requestors to approve their own changes** = `Off`
  - **Prohibit the most recent pusher from approving their own changes** = `On`
2. Save

This ensures every PR has at least one independent peer approval.

#### 8.2 Require CODEOWNERS approval for non-tfvars changes

The pipeline automatically detects if a PR changes anything other than `.tfvars` files. This includes:
- Terraform code (`.tf` files in `modules/` or `environments/`)
- Pipeline configuration (`.yml` files)
- Documentation (`.md` files)
- The `CODEOWNERS` file itself

To enforce CODEOWNERS review for these changes:

1. Create or choose an Azure DevOps group (or team) for code owners, for example: `CODEOWNERS`
2. Under **Automatically included reviewers**, add policies for each critical path:

**For modules (affects all environments):**
   - **Required reviewer**: `CODEOWNERS` group/team
   - **Path filter**: `modules/*`
   - **Required** = `On`

**For shared environment stack (affects all environments):**
   - **Required reviewer**: `CODEOWNERS` group/team
   - **Path filter**: `environments/*.tf`
   - **Required** = `On`

**For pipeline and core documentation:**
   - **Required reviewer**: `CODEOWNERS` group/team
   - **Path filter**: `*.yml;*.md;CODEOWNERS`
   - **Required** = `On`

3. Save

**Note**: The pipeline includes a reminder job that warns when non-tfvars files are changed. Branch policies provide the actual enforcement.

## Pipeline Stages

### Stage 1: DetectChanges

- Automatically discovers all environments in the `environments/` directory
- Compares current commit with previous or target branch
- Identifies modified files
- Determines which environments to process based on changed files
- Sets variables for downstream stages

### Stage 2: TerraformPlan

- **Condition**: Runs on all branches except `main`
- **Actions**:
  - Install Terraform
  - Initialize Terraform with Azure backend
  - Generate execution plan
  - Store plan artifacts
  - Create human-readable summary

### Stage 3: PRPlanValidation

- **Condition**: Runs only for Pull Requests
- **Actions**:
  - Verifies `TerraformPlan` stage succeeded
  - Acts as explicit merge gate signal for branch policy checks
  - Detects if non-tfvars files were changed and displays CODEOWNERS review reminder

### Stage 4: TerraformApply

- **Condition**: Runs only on `main` branch
- **Actions**:
  - Install Terraform
  - Initialize Terraform
  - Apply changes automatically
  - Store apply logs and summaries
  - Capture Terraform outputs
  - Create release tags (timestamped, permanent, and moving pointers)
  - Push tags to repository for rollback tracking

## Release Tagging and Rollback Strategy

The pipeline automatically creates git tags on successful deployments. These tags serve as clear markers for rollback points.

### Understanding the Tag System

For each successful `terraform apply` on the `main` branch, four tags are created:

1. **Timestamped Release** (permanent, immutable)
   ```
   release-example1-20260307-143022
   ```
   - Never changes once created
   - Full audit trail of all releases

2. **Permanent Environment Tag** (permanent, unique per release)
   ```
   env-example1  →  Points to release commit
   ```
   - Created at deployment time
   - Remains permanently pointing to that specific release

3. **Latest Release Pointer** (moving to current)
   ```
   env-example1-latest  →  Points to most recent deployment
   ```
   - Previous `latest` automatically rotated to `previous`

4. **Previous Release Pointer** (moving to prior)
   ```
   env-example1-previous  →  Points to prior deployment
   ```
   - Enables quick one-step rollback

### Viewing Release History

List all releases for an environment:

```bash
# See all timestamped releases
git tag -l "release-example1-*" | sort

# See release details
git tag -l --format='%(refname) %(contents)' "release-example1-*"

# Show commit and date for each tag
git tag -l --format='%(refname:short): %(creatordate:short)' "release-example1-*" | sort
```

### Performing a Rollback

**Quick rollback to previous release:**

```bash
# Fast one-step rollback
git checkout env-example1-previous
```

**Rollback to specific timestamped release:**

```bash
# List available releases
git tag -l "release-example1-*" | sort

# Checkout specific release
git checkout release-example1-20260307-125530
```

**After rollback:**

```bash
# Create a new branch from the rolled-back state
git checkout -b rollback/example1-to-previous

# Update any tfvars if needed
vi environments/example1/terraform.tfvars

# Commit and push
git add .
git commit -m "Rollback example1 to previous release"
git push origin rollback/example1-to-previous

# Create PR for review, then merge to main
# Pipeline will apply the rolled-back state
```

### Tag Message Content

Each tag contains detailed metadata:

```
Release tag for example1 environment

Timestamp: 2026-03-07 14:30:22 UTC
Build: 20260307.1
Build URL: https://dev.azure.com/org/project/_build/results?buildId=42
Commit: abc1234def5678
Branch: main
Environment: example1
```

View tag details:

```bash
git show release-example1-20260307-143022
```

## Viewing Results

### Plan Results (Non-Main Branches)

1. Go to the pipeline run
2. Click on **Artifacts**
3. Download:
   - `tfplan-{environment}-{buildId}` - Contains binary plan and JSON
   - `plan-summary-{environment}` - Markdown summary

### Apply Results (Main Branch)

1. Go to the pipeline run
2. Click on **Artifacts**
3. Download:
   - `apply-summary-{environment}` - Deployment summary with outputs
   - `apply-log-{environment}` - Full apply log

### In Pipeline Logs

All Terraform output is also visible in the pipeline logs for real-time monitoring.

## Workflow Examples

### Example 1: Modify Example1 Environment

```bash
# Make changes to example1
git checkout -b feature/update-example1
# Edit files in environments/example1/
git add environments/example1/
git commit -m "Update example1 node pool size"
git push origin feature/update-example1
```

**Result**: Pipeline runs `terraform plan` for example1 only

### Example 2: Modify AKS Module

```bash
# Make changes to module
git checkout -b feature/update-aks-module
# Edit files in modules/aks/
git add modules/aks/
git commit -m "Add new AKS feature"
git push origin feature/update-aks-module
```

**Result**: Pipeline runs `terraform plan` for both example1 and example2

### Example 3: Merge to Main

```bash
# After PR approval
git checkout main
git merge feature/update-example1
git push origin main
```

**Result**: Pipeline runs `terraform apply` for example1

### Example 4: Add New Environment

```bash
# Create new environment
git checkout -b feature/add-staging-env
mkdir -p environments/staging
# Copy and modify only tfvars from an existing environment
cp environments/example1/terraform.tfvars environments/staging/
# Edit environments/staging/terraform.tfvars with staging values
git add environments/staging/
git commit -m "Add staging environment"
git push origin feature/add-staging-env
```

**Result**: Pipeline automatically discovers and runs `terraform plan` for the new staging environment (no script changes needed!)

## Security Best Practices

1. **Storage Account Key**: Always mark `TF_STATE_STORAGE_ACCOUNT_KEY` as a secret in Azure DevOps
2. **State File Access**: Limit access to the Terraform state storage account using Azure RBAC
3. **Storage Encryption**: The storage account should have encryption at rest enabled (configured in setup)
4. **Service Connection Variable**: Store the service connection name in Azure DevOps pipeline variables or variable groups
5. **Service Connection Permissions**: Limit service principal to specific resource groups
6. **Branch Protection**: Enable branch policies on `main` and require this pipeline as a mandatory build validation
7. **Peer Review Enforcement**: Require at least one non-author approval for every PR
8. **CODEOWNERS Enforcement**: Require CODEOWNERS approval for `modules/` changes
9. **Environment Approvals**: Configure manual approval for production environments
10. **Secret Management**: Use Azure Key Vault for sensitive Terraform variables (passwords, keys, etc.)
11. **Variable Groups**: Use variable groups to share configuration across multiple pipelines securely
12. **State Locking**: Azure Storage backend automatically provides state locking via blob leases

## Troubleshooting

### Issue: Pipeline doesn't detect changes

**Solution**: Check the path filters in the trigger section match your changed files

### Issue: Terraform init fails

**Solution**: 
- Verify all required variables are set in Azure DevOps:
  - `AZURE_SERVICE_CONNECTION`
  - `TF_STATE_STORAGE_ACCOUNT_NAME`
  - `TF_STATE_RESOURCE_GROUP`
  - `TF_STATE_CONTAINER_NAME`
  - `TF_STATE_KEY_PREFIX`
  - `TF_STATE_STORAGE_ACCOUNT_KEY` (secret)
- Verify Azure service connection has proper permissions and is not expired
- Check that the storage account and container exist
- Verify the storage account key is correct and not expired
- Ensure the service principal has access to the storage account

### Issue: Matrix strategy doesn't work

**Solution**: Ensure the `environmentsMatrix` output variable from DetectChanges is properly formatted as a JSON object for matrix jobs

### Issue: Apply fails but plan succeeded

**Solution**: Check for:
- Azure quota limits
- Resource naming conflicts
- Permissions issues
- Network connectivity

## Customization

### Add New Environment

1. Create new environment folder: `environments/example3/`
2. Add only `terraform.tfvars` in that folder
3. That's it! The pipeline automatically discovers all environments - no code changes needed
4. Commit and push - the pipeline will detect and process the new environment

### Add Manual Approval

Edit the `TerraformApply` stage:

```yaml
environment: 'terraform-azure'  # This environment should have approvals configured
```

### Change Terraform Version

Update the variable:

```yaml
variables:
  terraformVersion: '1.6.0'  # New version
```

## Maintenance

### Regular Tasks

- Review and update Terraform version quarterly
- Rotate storage account keys periodically and update the secret in Azure DevOps
- Monitor storage account usage and costs
- Review and audit Terraform state file access logs
- Audit service connection permissions monthly
- Clean up old plan artifacts periodically
- Review and update Azure DevOps agent versions

### Monitoring

- Set up alerts for failed pipeline runs
- Monitor Azure resource usage
- Track deployment frequency and success rates
- Review plan artifacts for unexpected changes

## Additional Resources

- [Azure DevOps Pipeline Documentation](https://docs.microsoft.com/azure/devops/pipelines/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/)
- [AKS Documentation](https://docs.microsoft.com/azure/aks/)
