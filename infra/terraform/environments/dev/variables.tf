variable "project_name" {
  description = "Short name used for resource naming (lowercase, no spaces)."
  type        = string
}

variable "aws_region" {
  description = "AWS region for regional resources (S3, DynamoDB, IAM)."
  type        = string
  default     = "eu-west-2"
}

variable "github_org" {
  description = "GitHub org or username for OIDC trust (repo owner)."
  type        = string
}

variable "github_repo" {
  description = "GitHub repository name for OIDC trust."
  type        = string
}

variable "additional_tags" {
  description = "Extra tags merged into default_tags on the AWS provider."
  type        = map(string)
  default     = {}
}
