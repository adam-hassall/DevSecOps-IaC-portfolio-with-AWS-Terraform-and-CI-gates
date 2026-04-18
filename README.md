# DevSecOps portfolio: AWS Terraform with CI security gates

Small, interview-friendly repository that shows how you treat **infrastructure as code**, **least-privilege CI authentication**, and **shift-left** checks (linting, static analysis for Terraform, and secret scanning).

## What is in this repo

| Area | Contents |
|------|----------|
| **App** | Minimal static site in [`app/`](app/) (HTML/CSS), uploaded to S3 by Terraform. |
| **IaC** | Terraform [`infra/terraform/environments/dev/`](infra/terraform/environments/dev/) composing modules under [`infra/terraform/modules/`](infra/terraform/modules/). |
| **AWS** | Remote state bucket (encrypted, versioned, private), DynamoDB state lock, GitHub OIDC IAM role, CloudFront + private S3 origin (OAC), access-log bucket with lifecycle expiry. |
| **CI** | [`.github/workflows/iac-ci.yml`](.github/workflows/iac-ci.yml): `fmt`, `validate`, TFLint, Checkov, Gitleaks, and an optional OIDC-based `terraform plan`. |

## Architecture

```mermaid
flowchart TB
  subgraph ci [GitHub Actions]
    fmt[fmt_validate]
    lint[TFLint]
    cov[Checkov]
    gl[Gitleaks]
    plan[terraform_plan_OIDC]
  end

  subgraph aws [AWS account]
    oidc[GitHub_OIDC_IAM_role]
    cf[CloudFront]
    s3s[S3_site_private]
    s3l[S3_access_logs]
    s3t[S3_tfstate]
    ddb[DynamoDB_lock]
  end

  dev[You] -->|PR| ci
  fmt --> plan
  lint --> plan
  cov --> plan
  gl --> plan
  plan -->|AssumeRoleWithWebIdentity| oidc
  oidc -->|read_plan_state| s3t
  oidc -->|read_plan_state| ddb
  users[Viewers] -->|HTTPS| cf
  cf -->|OAC| s3s
  cf -->|access_logs| s3l
```

## Security controls (plain language)

- **Private origin**: The website bucket does not expose a public website endpoint. Only CloudFront reaches objects, via **origin access control** and a bucket policy scoped to the distribution ARN.
- **Encryption**: S3 buckets use **SSE-S3 (AES-256)**. Terraform state is **versioned** and protected by **public access block** settings.
- **State safety**: State lives in a **dedicated bucket** with a **DynamoDB lock table** (point-in-time recovery enabled on the table).
- **Observability**: CloudFront **standard logs** land in a separate bucket with a **90-day expiration** rule to limit long-term retention cost.
- **CI credentials**: The GitHub Actions role uses **OIDC** (no long-lived `AWS_ACCESS_KEY_ID` / secret key in the repo). The role combines **read-only AWS access** for planning with **narrow state bucket and lock table** permissions.
- **Supply chain**: Workflow actions are pinned to **full commit SHAs**; [Dependabot](.github/dependabot.yml) proposes updates for GitHub Actions.

## Prerequisites

- Terraform **1.6+** (CI uses 1.9.x).
- An AWS account and a profile or environment credentials for your **first** bootstrap apply (after that, plans can run from CI with OIDC).
- This repository pushed to **GitHub** under the same `github_org` / `github_repo` you pass to Terraform (the OIDC trust is tied to that repo).

## Bootstrap: first deploy (local state, then migrate)

These steps avoid the “chicken and egg” problem between remote state and the resources that define it.

1. **Clone** and copy variables:

   ```bash
   cp infra/terraform/environments/dev/terraform.tfvars.example infra/terraform/environments/dev/terraform.tfvars
   ```

   Edit `terraform.tfvars`: set `project_name`, `aws_region`, `github_org`, and `github_repo` to match **this** GitHub repository.

2. **Initialize and apply** (local backend):

   ```bash
   cd infra/terraform/environments/dev
   terraform init
   terraform plan
   terraform apply
   ```

3. **Note outputs**: `terraform_state_bucket`, `terraform_lock_table`, `github_actions_role_arn`, and `site_url`.

4. **Migrate state to S3** (recommended):

   - Copy [`infra/terraform/backend.tf.example`](infra/terraform/backend.tf.example) to `infra/terraform/environments/dev/backend.tf`.
   - Fill in `bucket`, `region`, and `dynamodb_table` from the apply outputs.
   - Run:

     ```bash
     terraform init -migrate-state
     ```

5. **Wire GitHub Actions** (repository **Variables**, not secrets, unless you prefer secrets):

   | Variable | Example | Purpose |
   |----------|---------|---------|
   | `TERRAFORM_PLAN_ROLE_ARN` | `arn:aws:iam::123456789012:role/...` | OIDC role from Terraform output |
   | `AWS_REGION` | `eu-west-2` | Region for backend + providers |
   | `TF_STATE_BUCKET` | `myproj-tfstate-123456789012` | State bucket name |
   | `TF_LOCK_TABLE` | `myproj-tf-lock` | DynamoDB lock table name |
   | `PROJECT_NAME` | Same as `project_name` in tfvars | Keeps CI plan aligned with state |
   | `GITHUB_ORG` | Same as Terraform `github_org` | |
   | `GITHUB_REPO` | Same as Terraform `github_repo` | |

   Until these are set, the workflow still runs **fmt / validate / TFLint / Checkov / Gitleaks**; the **plan** job is skipped.

6. **Commit the lock file** after your first successful `terraform init` (generates `.terraform.lock.hcl`):

   ```bash
   git add .terraform.lock.hcl
   git commit -m "Add Terraform dependency lock file"
   ```

## Local security scans (optional)

Install tools locally, then from the repository root:

```bash
# Terraform formatting (from repository root)
terraform fmt -recursive infra/terraform

# Validate the dev stack (from repository root)
cd infra/terraform/environments/dev
terraform init -backend=false
terraform validate
cd ../../../../

# TFLint (from repository root; ruleset is in infra/terraform/.tflint.hcl)
cd infra/terraform
tflint --init
tflint --recursive --format compact
cd ../..

# Checkov (from repository root)
checkov -d infra/terraform --framework terraform

# tfsec (optional; from repository root)
tfsec infra/terraform
```

## Project layout

```text
app/                              # Static site source
infra/terraform/
  environments/dev/               # Root module for “dev”
  modules/
    github_oidc/                  # IAM OIDC provider + CI role
    s3_cloudfront/                # Private S3 + CloudFront + OAC + object uploads
  backend.tf.example              # Template for S3 remote backend
.github/
  workflows/iac-ci.yml
  dependabot.yml
```

## Talking points for your CV or interviews

- You **designed least-privilege CI** using GitHub’s OIDC integration instead of storing static AWS keys.
- You **separated duties**: broad read-only visibility for refresh/plan, plus **explicit** state object and lock table permissions.
- You **shifted security left** with mandatory IaC scanning (Checkov), linting (TFLint), and **secret detection** (Gitleaks) on every change.
- You can explain **trade-offs**: default CloudFront certificate vs bringing your own domain and ACM; when to add WAF, custom error pages, and S3 access logging for the origin bucket in higher environments.

## License

This project is released under the [MIT License](LICENSE).
