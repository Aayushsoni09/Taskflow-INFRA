# terraform/modules/iam/main.tf
#
# Creates a least-privilege IAM user for the CI/CD pipeline.
#
# PRINCIPLE OF LEAST PRIVILEGE: this user can ONLY push/pull from ECR.
# It cannot create EC2 instances, access S3, modify IAM, or do anything else.
# If these credentials leak, the blast radius is limited to ECR.
#
# In a more mature setup you'd replace this with GitHub Actions OIDC
# (no long-lived keys at all) — we'll add that in the CI/CD phase.

# ── IAM User ─────────────────────────────────────────────────────────────────
resource "aws_iam_user" "cicd" {
  name = "${var.project_name}-cicd"
  path = "/service-accounts/" # Organises users by purpose in IAM

  tags = {
    Description = "CI/CD pipeline user for ECR image push"
    ManagedBy   = "terraform"
  }
}

# ── Access Key ────────────────────────────────────────────────────────────────
# Generates programmatic credentials (Access Key ID + Secret Access Key).
# These go into your GitHub Actions secrets or local AWS profile.
resource "aws_iam_access_key" "cicd" {
  user = aws_iam_user.cicd.name
}

# ── Policy: ECR Push ──────────────────────────────────────────────────────────
# This policy is attached directly to the user (inline policy).
# It grants ONLY the exact actions needed to build and push Docker images.
#
# Breaking down each action:
#   GetAuthorizationToken   → "docker login" to ECR (account-level, no Resource restriction possible)
#   InitiateLayerUpload     → start uploading an image layer
#   UploadLayerPart         → send the layer data in chunks
#   CompleteLayerUpload     → finalise the layer upload
#   BatchCheckLayerAvailability → check if layers already exist (avoids re-uploading)
#   PutImage                → write the final image manifest
#   DescribeRepositories    → list repos (used by docker to verify the repo exists)
#   DescribeImages          → list images (used in verify step)
#   ListImages              → list image tags
resource "aws_iam_user_policy" "ecr_push" {
  name = "${var.project_name}-ecr-push"
  user = aws_iam_user.cicd.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ECRAuthToken"
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
        # Note: GetAuthorizationToken cannot be scoped to a specific repo —
        # it's an account-level action. All other actions ARE scoped below.
      },
      {
        Sid    = "ECRRepositoryAccess"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart",
          "ecr:DescribeRepositories",
          "ecr:DescribeImages",
          "ecr:ListImages",
          "ecr:BatchGetImage",      # Needed for docker pull (used in verify step)
          "ecr:GetDownloadUrlForLayer", # Needed for docker pull
        ]
        # Resource scoped to ONLY this project's repos — not all ECR in your account
        Resource = "arn:aws:ecr:*:*:repository/${var.project_name}*"
      }
    ]
  })
}
