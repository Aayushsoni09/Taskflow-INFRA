# terraform/modules/ecr/outputs.tf

output "repository_url" {
  description = "Full ECR URL — use this in docker push and K8s deployment manifests"
  value       = aws_ecr_repository.frontend.repository_url
  # Example: 123456789.dkr.ecr.ap-south-1.amazonaws.com/taskflow-frontend
}

output "repository_arn" {
  description = "ECR repository ARN"
  value       = aws_ecr_repository.frontend.arn
}

output "repository_name" {
  description = "Short repository name"
  value       = aws_ecr_repository.frontend.name
}

output "registry_id" {
  description = "AWS account ID that owns this registry"
  value       = aws_ecr_repository.frontend.registry_id
}
