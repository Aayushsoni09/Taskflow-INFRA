# terraform/variables.tf
#
# All input variables for the root module.
# Variables let you reuse the same Terraform code across dev/prod
# by just changing the values — no copy-pasting infrastructure code.

variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-south-1" # Mumbai — closest to India
}

variable "project_name" {
  description = "Project name — used as a prefix on all resource names"
  type        = string
  default     = "taskflow"
}

variable "environment" {
  description = "Deployment environment (dev or prod)"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be 'dev' or 'prod'."
  }
}

variable "tags" {
  description = "Common tags applied to every AWS resource — makes cost tracking easy"
  type        = map(string)
  default     = {}
}
