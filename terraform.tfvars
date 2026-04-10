# terraform/terraform.tfvars
#
# Actual values for your dev environment.
# terraform.tfvars is automatically loaded by Terraform.
# For prod, you'd create terraform.prod.tfvars and pass it with -var-file.
#
# NEVER commit secrets here. Only non-sensitive config.

aws_region   = "ap-south-1"
project_name = "taskflow"
environment  = "dev"

tags = {
  Owner   = "Aayush Soni"
  CostCenter = "learning"
}
