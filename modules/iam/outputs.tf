# terraform/modules/iam/outputs.tf

output "cicd_user_name" {
  description = "IAM username"
  value       = aws_iam_user.cicd.name
}

output "cicd_user_arn" {
  description = "IAM user ARN — used by ECR resource policy"
  value       = aws_iam_user.cicd.arn
}

output "cicd_access_key_id" {
  description = "AWS Access Key ID for CI/CD user"
  value       = aws_iam_access_key.cicd.id
  sensitive   = false # Key ID is not a secret
}

output "cicd_secret_access_key" {
  description = "AWS Secret Access Key — store in GitHub Actions secrets, never in code"
  value       = aws_iam_access_key.cicd.secret
  sensitive   = true # Terraform will mask this in logs
}
