# terraform/modules/ecr/variables.tf

variable "project_name" {
  description = "Project name prefix"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "cicd_user_arn" {
  description = "ARN of the CI/CD IAM user — granted push access via repository policy"
  type        = string
}

variable "image_retention_count" {
  description = "Number of images to keep per tag prefix — older ones are deleted automatically"
  type        = number
  default     = 10
}
