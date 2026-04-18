output "terraform_state_bucket" {
  description = "S3 bucket for remote Terraform state (after migration)."
  value       = aws_s3_bucket.tfstate.id
}

output "terraform_lock_table" {
  description = "DynamoDB table for state locking."
  value       = aws_dynamodb_table.tf_lock.name
}

output "github_actions_role_arn" {
  description = "Configure this ARN as GitHub Actions variable TERRAFORM_PLAN_ROLE_ARN."
  value       = module.github_oidc.github_actions_role_arn
}

output "site_url" {
  description = "HTTPS URL of the static site."
  value       = module.site.cloudfront_url
}

output "cloudfront_domain_name" {
  description = "CloudFront distribution domain name."
  value       = module.site.cloudfront_domain_name
}
