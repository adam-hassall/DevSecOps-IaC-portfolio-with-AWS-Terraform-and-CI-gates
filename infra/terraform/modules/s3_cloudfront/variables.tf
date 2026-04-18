variable "project_name" {
  description = "Short name used for resource naming."
  type        = string
}

variable "content_path" {
  description = "Absolute path to static files to upload (e.g. app/)."
  type        = string
}

variable "access_logs_bucket_id" {
  description = "S3 bucket ID (name) where CloudFront access logs are delivered."
  type        = string
}

variable "access_logs_bucket_arn" {
  description = "ARN of the access logs bucket (for bucket policy)."
  type        = string
}

variable "access_logs_bucket_domain_name" {
  description = "Regional domain name of the access logs bucket (for CloudFront logging_config)."
  type        = string
}

variable "cloudfront_log_prefix" {
  description = "S3 key prefix for CloudFront standard logs."
  type        = string
  default     = "cloudfront/"
}

variable "tags" {
  description = "Tags applied to created resources."
  type        = map(string)
  default     = {}
}
