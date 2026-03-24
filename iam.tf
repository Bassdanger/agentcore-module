# -----------------------------------------------------------------------------
# IAM Role – Agent Runtime
# -----------------------------------------------------------------------------

resource "aws_iam_role" "runtime" {
  count = var.create_runtime ? 1 : 0

  name_prefix = "${local.name_prefix}-runtime-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "bedrock-agentcore.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = local.account_id
          }
        }
      }
    ]
  })

  tags = local.tags
}

resource "aws_iam_role_policy" "runtime_ecr" {
  count = var.create_runtime ? 1 : 0

  name_prefix = "ecr-pull-"
  role        = aws_iam_role.runtime[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ECRAuth"
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
        ]
        Resource = "*"
      },
      {
        Sid    = "ECRPull"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
        ]
        Resource = var.runtime_container_uri != null ? "arn:${local.partition}:ecr:${local.region}:${local.account_id}:repository/*" : (var.create_ecr ? aws_ecr_repository.this[0].arn : "*")
      },
    ]
  })
}

resource "aws_iam_role_policy" "runtime_logs" {
  count = var.create_runtime ? 1 : 0

  name_prefix = "logs-"
  role        = aws_iam_role.runtime[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
        ]
        Resource = "arn:${local.partition}:logs:${local.region}:${local.account_id}:log-group:/aws/bedrock-agentcore/*"
      },
    ]
  })
}

resource "aws_iam_role_policy" "runtime_kms" {
  count = var.create_runtime ? 1 : 0

  name_prefix = "kms-"
  role        = aws_iam_role.runtime[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey",
        ]
        Resource = local.kms_key_arn
      },
    ]
  })
}

resource "aws_iam_role_policy" "runtime_bedrock" {
  count = var.create_runtime ? 1 : 0

  name_prefix = "bedrock-"
  role        = aws_iam_role.runtime[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "BedrockModelInvocation"
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream",
        ]
        Resource = [
          "arn:${local.partition}:bedrock:${local.region}::foundation-model/*",
          "arn:${local.partition}:bedrock:${local.region}:${local.account_id}:inference-profile/*",
          "arn:${local.partition}:bedrock:*::foundation-model/*",
        ]
      },
    ]
  })
}

resource "aws_iam_role_policy" "runtime_vpc" {
  count = var.create_runtime ? 1 : 0

  name_prefix = "vpc-eni-"
  role        = aws_iam_role.runtime[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:CreateNetworkInterface",
          "ec2:DescribeNetworkInterfaces",
          "ec2:DeleteNetworkInterface",
          "ec2:DescribeSubnets",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeVpcs",
        ]
        Resource = "*"
      },
    ]
  })
}

# -----------------------------------------------------------------------------
# IAM Role – Gateway
# -----------------------------------------------------------------------------

resource "aws_iam_role" "gateway" {
  count = var.create_gateway ? 1 : 0

  name_prefix = "${local.name_prefix}-gateway-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "bedrock-agentcore.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = local.account_id
          }
        }
      }
    ]
  })

  tags = local.tags
}

resource "aws_iam_role_policy" "gateway_lambda" {
  count = var.create_gateway && length(var.gateway_targets) > 0 ? 1 : 0

  name_prefix = "lambda-invoke-"
  role        = aws_iam_role.gateway[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "lambda:InvokeFunction"
        Resource = [for t in var.gateway_targets : t.lambda_arn]
      },
    ]
  })
}

resource "aws_iam_role_policy" "gateway_kms" {
  count = var.create_gateway ? 1 : 0

  name_prefix = "kms-"
  role        = aws_iam_role.gateway[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey",
        ]
        Resource = local.kms_key_arn
      },
    ]
  })
}

# -----------------------------------------------------------------------------
# IAM Role – Memory
# -----------------------------------------------------------------------------

resource "aws_iam_role" "memory" {
  count = var.create_memory ? 1 : 0

  name_prefix = "${local.name_prefix}-memory-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "bedrock-agentcore.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = local.account_id
          }
        }
      }
    ]
  })

  tags = local.tags
}

resource "aws_iam_role_policy" "memory_kms" {
  count = var.create_memory ? 1 : 0

  name_prefix = "kms-"
  role        = aws_iam_role.memory[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
          "kms:DescribeKey",
        ]
        Resource = local.kms_key_arn
      },
    ]
  })
}
