# terraform/main.tf
#
# This is the root module — it wires together all child modules.
# Think of modules like functions: they take inputs (variables) and
# return outputs. The root module calls them all in the right order.
#
# Terraform figures out the dependency graph automatically.
# If module B uses an output from module A, Terraform creates A first.

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0" # Allows 5.x but not 6.x — prevents surprise breaking changes
    }
  }

  # REMOTE STATE — stores terraform.tfstate in S3 instead of your laptop.
  # This is critical for team use and CI/CD: everyone shares the same state.
  # Uncomment this block after you create the S3 bucket (Step 0 below).
  #
  # backend "s3" {
  #   bucket         = "taskflow-terraform-state-<your-account-id>"
  #   key            = "dev/terraform.tfstate"
  #   region         = "ap-south-1"
  #   encrypt        = true
  #   dynamodb_table = "taskflow-terraform-locks" # Prevents simultaneous applies
  # }
}

provider "aws" {
  region = var.aws_region

  # All resources get these tags automatically — no need to add them manually.
  # This is how you track costs per project in AWS Cost Explorer.
  default_tags {
    tags = merge(var.tags, {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Repository  = "github.com/Aayushsoni09/Taskflow"
    })
  }
}

# ── Module: IAM ───────────────────────────────────────────────────────────────
# Creates the CI/CD user with least-privilege ECR permissions
module "iam" {
  source = "./modules/iam"

  project_name = var.project_name
  environment  = var.environment
}

# ── Module: ECR ───────────────────────────────────────────────────────────────
# Creates the private container registry for the Docker image
module "ecr" {
  source = "./modules/ecr"

  project_name = var.project_name
  environment  = var.environment

  # Give the CI/CD user permission to push images
  cicd_user_arn = module.iam.cicd_user_arn
}
