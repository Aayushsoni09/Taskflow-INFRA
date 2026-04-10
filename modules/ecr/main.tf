# terraform/modules/ecr/main.tf
#
# Creates a private ECR repository — this is where your Docker images live.
#
# Key features configured here:
#   1. Image scanning on every push (free CVE detection)
#   2. AES256 encryption at rest
#   3. Lifecycle policy (auto-delete old images to save storage costs)
#   4. Repository policy (who can push/pull)

# ── ECR Repository ────────────────────────────────────────────────────────────
resource "aws_ecr_repository" "frontend" {
  name                 = "${var.project_name}-frontend"
  image_tag_mutability = "MUTABLE"
  # MUTABLE means you can overwrite the 'latest' tag — needed for our tagging strategy.
  # IMMUTABLE would prevent overwriting any tag — more secure but requires unique tags always.

  # Scan every image for CVEs as soon as it's pushed.
  # Results appear in ECR console within ~30 seconds.
  # This is free — no extra cost.
  image_scanning_configuration {
    scan_on_push = true
  }

  # Encrypt images at rest using AWS-managed keys.
  # For stricter compliance you'd use KMS with a customer-managed key.
  encryption_configuration {
    encryption_type = "AES256"
  }
}

# ── Lifecycle Policy ──────────────────────────────────────────────────────────
# Without this, ECR will store every image you ever push — storage costs add up.
# This policy automatically deletes old images, keeping your registry tidy.
#
# Rule 1: Keep only the last 10 images tagged with a git SHA (e.g. a3f9c12)
# Rule 2: Delete untagged images after 1 day (these are intermediate build layers)
resource "aws_ecr_lifecycle_policy" "frontend" {
  repository = aws_ecr_repository.frontend.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep last 10 SHA-tagged images"
        selection = {
          tagStatus     = "tagged"
          tagPrefixList = ["sha-"] # Matches tags like sha-a3f9c12
          countType     = "imageCountMoreThan"
          countNumber   = 10
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Remove untagged images after 1 day"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = { type = "expire" }
      }
    ]
  })
}

# ── Repository Policy ─────────────────────────────────────────────────────────
# Controls WHO can push and pull from this repository.
# This is a resource-based policy (attached to the ECR repo itself),
# separate from the identity-based policy on the IAM user.
#
# Think of it as two locks:
#   IAM policy on user  → "this user is allowed to push to ECR repos named taskflow*"
#   Repository policy   → "this repo accepts pushes from the taskflow-cicd user"
# Both must allow the action for it to succeed.
resource "aws_ecr_repository_policy" "frontend" {
  repository = aws_ecr_repository.frontend.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowCICDPush"
        Effect = "Allow"
        Principal = {
          AWS = var.cicd_user_arn
        }
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
        ]
      },
      {
        # EKS nodes need to pull images at deployment time.
        # We use a wildcard on the account — we'll lock this down to the
        # specific EKS node role ARN when we create the cluster in Phase 2.
        Sid    = "AllowEKSPull"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action = [
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:BatchCheckLayerAvailability",
        ]
      }
    ]
  })
}

# ── Data source: current AWS account ─────────────────────────────────────────
# Fetches your AWS account ID dynamically — no hardcoding.
# Used above to build the EKS pull policy ARN.
data "aws_caller_identity" "current" {}
