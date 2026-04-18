variable "github_org" {
  description = "GitHub organization or user that owns the repository."
  type        = string
}

variable "github_repo" {
  description = "Repository name (without org)."
  type        = string
}

variable "role_name" {
  description = "IAM role name assumed by GitHub Actions."
  type        = string
}

variable "terraform_state_bucket_arn" {
  description = "ARN of the S3 bucket used for Terraform remote state."
  type        = string
}

variable "terraform_state_lock_table_arn" {
  description = "ARN of the DynamoDB table used for Terraform state locking."
  type        = string
}

variable "tags" {
  description = "Tags applied to created resources."
  type        = map(string)
  default     = {}
}
