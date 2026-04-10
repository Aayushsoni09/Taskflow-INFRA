# terraform/outputs.tf
#
# Outputs are values Terraform prints after apply.
# They're also how modules share data with each other,
# and how your CI/CD pipeline reads values like the ECR URI.

output "ecr_repository_url" {
  description = "Full ECR repository URL — used in docker push and K8s manifests"
  value       = module.ecr.repository_url
}

output "ecr_repository_arn" {
  description = "ECR repository ARN"
  value       = module.ecr.repository_arn
}

output "cicd_user_name" {
  description = "IAM username for the CI/CD pipeline"
  value       = module.iam.cicd_user_name
}

output "cicd_user_arn" {
  description = "IAM user ARN"
  value       = module.iam.cicd_user_arn
}

output "aws_region" {
  description = "AWS region everything is deployed in"
  value       = var.aws_region
}
