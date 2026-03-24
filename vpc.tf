# -----------------------------------------------------------------------------
# VPC – fully private, no IGW, no NAT, endpoint-only connectivity
# -----------------------------------------------------------------------------

resource "aws_vpc" "this" {
  count = var.create_vpc ? 1 : 0

  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-vpc"
  })
}

# -----------------------------------------------------------------------------
# Private Subnets
# -----------------------------------------------------------------------------

resource "aws_subnet" "private" {
  count = var.create_vpc ? var.vpc_az_count : 0

  vpc_id                  = aws_vpc.this[0].id
  cidr_block              = cidrsubnet(var.vpc_cidr, var.vpc_private_subnet_newbits, count.index)
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = false

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-private-${local.azs[count.index]}"
    Tier = "private"
  })
}

# -----------------------------------------------------------------------------
# Route Tables (no routes to IGW or NAT – fully isolated)
# -----------------------------------------------------------------------------

resource "aws_route_table" "private" {
  count = var.create_vpc ? 1 : 0

  vpc_id = aws_vpc.this[0].id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-private-rt"
  })
}

resource "aws_route_table_association" "private" {
  count = var.create_vpc ? var.vpc_az_count : 0

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[0].id
}

# -----------------------------------------------------------------------------
# Security Groups
# -----------------------------------------------------------------------------

resource "aws_security_group" "runtime" {
  count = var.create_vpc ? 1 : 0

  name_prefix = "${local.name_prefix}-runtime-"
  description = "AgentCore runtime - egress to VPC endpoints only"
  vpc_id      = aws_vpc.this[0].id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-runtime-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_egress_rule" "runtime_to_endpoints" {
  count = var.create_vpc ? 1 : 0

  security_group_id            = aws_security_group.runtime[0].id
  description                  = "HTTPS to VPC endpoints"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.endpoints[0].id
}

resource "aws_security_group" "endpoints" {
  count = var.create_vpc ? 1 : 0

  name_prefix = "${local.name_prefix}-vpce-"
  description = "VPC endpoints - ingress from runtime SG on 443"
  vpc_id      = aws_vpc.this[0].id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-vpce-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_ingress_rule" "endpoints_from_runtime" {
  count = var.create_vpc ? 1 : 0

  security_group_id            = aws_security_group.endpoints[0].id
  description                  = "HTTPS from runtime"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.runtime[0].id
}

# -----------------------------------------------------------------------------
# VPC Endpoints – Interface Endpoints (PrivateLink)
#
# Endpoints are created when BOTH create_vpc_endpoints is true AND either
# create_vpc is true (new VPC) or an existing VPC is provided.
# -----------------------------------------------------------------------------

locals {
  should_create_endpoints = var.create_vpc_endpoints && (var.create_vpc || var.existing_vpc_id != null)

  interface_endpoint_services = local.should_create_endpoints ? {
    "bedrock-agentcore"         = "com.amazonaws.${local.region}.bedrock-agentcore"
    "bedrock-agentcore-gateway" = "com.amazonaws.${local.region}.bedrock-agentcore.gateway"
    "ecr-api"                   = "com.amazonaws.${local.region}.ecr.api"
    "ecr-dkr"                   = "com.amazonaws.${local.region}.ecr.dkr"
    "logs"                      = "com.amazonaws.${local.region}.logs"
    "kms"                       = "com.amazonaws.${local.region}.kms"
    "sts"                       = "com.amazonaws.${local.region}.sts"
    "monitoring"                = "com.amazonaws.${local.region}.monitoring"
    "bedrock-runtime"           = "com.amazonaws.${local.region}.bedrock-runtime"
    "bedrock"                   = "com.amazonaws.${local.region}.bedrock"
    "lambda"                    = "com.amazonaws.${local.region}.lambda"
  } : {}
}

resource "aws_vpc_endpoint" "interface" {
  for_each = local.interface_endpoint_services

  vpc_id              = local.vpc_id
  service_name        = each.value
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = local.private_subnet_ids
  security_group_ids  = [local.endpoint_sg_id]

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-vpce-${each.key}"
  })
}

# -----------------------------------------------------------------------------
# VPC Endpoint – S3 Gateway Endpoint (used by ECR for image layers)
# -----------------------------------------------------------------------------

resource "aws_vpc_endpoint" "s3" {
  count = local.should_create_endpoints && var.create_vpc ? 1 : 0

  vpc_id            = local.vpc_id
  service_name      = "com.amazonaws.${local.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private[0].id]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowECRAndLogs"
        Effect    = "Allow"
        Principal = "*"
        Action = [
          "s3:GetObject",
          "s3:GetBucketLocation",
          "s3:ListBucket",
        ]
        Resource = [
          "arn:${local.partition}:s3:::prod-${local.region}-starport-layer-bucket/*",
          "arn:${local.partition}:s3:::prod-${local.region}-starport-layer-bucket",
        ]
      }
    ]
  })

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-vpce-s3"
  })
}

# -----------------------------------------------------------------------------
# Default Security Group – restrict all traffic (Wiz compliance)
# -----------------------------------------------------------------------------

resource "aws_default_security_group" "default" {
  count = var.create_vpc ? 1 : 0

  vpc_id = aws_vpc.this[0].id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-default-sg-restricted"
  })
}

# -----------------------------------------------------------------------------
# VPC Flow Logs (Wiz compliance – network visibility)
# -----------------------------------------------------------------------------

resource "aws_flow_log" "vpc" {
  count = var.create_vpc ? 1 : 0

  vpc_id                   = aws_vpc.this[0].id
  traffic_type             = "ALL"
  log_destination_type     = "cloud-watch-logs"
  log_destination          = aws_cloudwatch_log_group.vpc_flow_logs[0].arn
  iam_role_arn             = aws_iam_role.vpc_flow_logs[0].arn
  max_aggregation_interval = 60

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-vpc-flow-logs"
  })
}

resource "aws_cloudwatch_log_group" "vpc_flow_logs" {
  count = var.create_vpc ? 1 : 0

  name              = "/aws/vpc/flow-logs/${local.name_prefix}"
  retention_in_days = var.log_retention_days
  kms_key_id        = local.kms_key_arn

  tags = local.tags
}

resource "aws_iam_role" "vpc_flow_logs" {
  count = var.create_vpc ? 1 : 0

  name_prefix = "${local.name_prefix}-vpc-flow-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "vpc-flow-logs.amazonaws.com"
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

resource "aws_iam_role_policy" "vpc_flow_logs" {
  count = var.create_vpc ? 1 : 0

  name_prefix = "vpc-flow-logs-"
  role        = aws_iam_role.vpc_flow_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams",
        ]
        Resource = "${aws_cloudwatch_log_group.vpc_flow_logs[0].arn}:*"
      }
    ]
  })
}
