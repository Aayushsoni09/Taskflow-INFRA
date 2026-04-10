# terraform/push-image.ps1
#
# Run this script AFTER terraform apply to build and push the Docker image to ECR.
# It reads the ECR URL from Terraform outputs automatically — no hardcoding.
#
# Usage:
#   cd terraform
#   .\push-image.ps1

$ErrorActionPreference = "Stop"

Write-Host "`n==> Reading ECR URL from Terraform outputs..." -ForegroundColor Cyan
$ECR_URL = terraform output -raw ecr_repository_url
$REGION  = terraform output -raw aws_region

Write-Host "    ECR URL : $ECR_URL"
Write-Host "    Region  : $REGION"

# Get the git SHA for the immutable tag
$GIT_SHA = git rev-parse --short HEAD
Write-Host "    Git SHA : $GIT_SHA"

# Extract the registry hostname (everything before the first /)
$REGISTRY = $ECR_URL.Split("/")[0]

Write-Host "`n==> Authenticating Docker to ECR..." -ForegroundColor Cyan
aws ecr get-login-password --region $REGION --profile taskflow-cicd |
  docker login --username AWS --password-stdin $REGISTRY

Write-Host "`n==> Building Docker image..." -ForegroundColor Cyan
Set-Location ..
docker build `
  --build-arg APP_VERSION="1.0.0" `
  --build-arg GIT_SHA=$GIT_SHA `
  -t "taskflow:local" .

Write-Host "`n==> Tagging image..." -ForegroundColor Cyan
docker tag "taskflow:local" "${ECR_URL}:latest"
docker tag "taskflow:local" "${ECR_URL}:sha-${GIT_SHA}"

Write-Host "`n==> Pushing to ECR..." -ForegroundColor Cyan
docker push "${ECR_URL}:latest"
docker push "${ECR_URL}:sha-${GIT_SHA}"

Write-Host "`n✅ Done! Images pushed:" -ForegroundColor Green
Write-Host "   ${ECR_URL}:latest"
Write-Host "   ${ECR_URL}:sha-${GIT_SHA}"

Write-Host "`n==> Verifying in ECR..." -ForegroundColor Cyan
Set-Location terraform
aws ecr describe-images `
  --repository-name "taskflow-frontend" `
  --region $REGION `
  --profile taskflow-cicd `
  --output table
