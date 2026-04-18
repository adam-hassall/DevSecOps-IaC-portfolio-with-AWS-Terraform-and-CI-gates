data "aws_caller_identity" "current" {}

locals {
  common_tags = merge(
    {
      Project     = var.project_name
      ManagedBy   = "terraform"
      Environment = "dev"
      Repository  = "${var.github_org}/${var.github_repo}"
    },
    var.additional_tags
  )

  app_content_path = abspath("${path.module}/../../../../app")
}

resource "aws_s3_bucket" "tfstate" {
  bucket = "${var.project_name}-tfstate-${data.aws_caller_identity.current.account_id}"

  tags = local.common_tags
}

resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    bucket_key_enabled = true

    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket" "access_logs" {
  bucket = "${var.project_name}-access-logs-${data.aws_caller_identity.current.account_id}"

  tags = local.common_tags
}

resource "aws_s3_bucket_public_access_block" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "access_logs" {
  bucket = aws_s3_bucket.access_logs.id

  rule {
    id     = "expire_cloudfront_logs"
    status = "Enabled"

    filter {
      prefix = "cloudfront/"
    }

    expiration {
      days = 90
    }
  }
}

resource "aws_dynamodb_table" "tf_lock" {
  name         = "${var.project_name}-tf-lock"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }

  tags = local.common_tags
}

module "github_oidc" {
  source = "../../modules/github_oidc"

  github_org                     = var.github_org
  github_repo                    = var.github_repo
  role_name                      = "${var.project_name}-gha-terraform-plan"
  terraform_state_bucket_arn     = aws_s3_bucket.tfstate.arn
  terraform_state_lock_table_arn = aws_dynamodb_table.tf_lock.arn
  tags                           = local.common_tags
}

module "site" {
  source = "../../modules/s3_cloudfront"

  project_name                   = var.project_name
  content_path                   = local.app_content_path
  access_logs_bucket_id          = aws_s3_bucket.access_logs.id
  access_logs_bucket_arn         = aws_s3_bucket.access_logs.arn
  access_logs_bucket_domain_name = aws_s3_bucket.access_logs.bucket_regional_domain_name
  cloudfront_log_prefix          = "cloudfront/"
  tags                           = local.common_tags
}
