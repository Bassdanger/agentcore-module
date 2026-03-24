# -----------------------------------------------------------------------------
# VPC — existing VPC only
#
# Optional: create runtime + endpoint security groups when both
# existing_*_security_group_id variables are null.
#
# Interface endpoints (PrivateLink) when create_vpc_endpoints is true. Ensure an
# S3 gateway endpoint exists on private route tables if required by your setup.
# -----------------------------------------------------------------------------

resource "aws_security_group" "agent_runtime" {
  count = local.create_agent_security_groups ? 1 : 0

  name_prefix = "${local.name_prefix}-runtime-"
  description = "AgentCore runtime - egress to VPC endpoints only"
  vpc_id      = local.vpc_id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-runtime-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_security_group" "agent_endpoints" {
  count = local.create_agent_security_groups ? 1 : 0

  name_prefix = "${local.name_prefix}-vpce-"
  description = "VPC endpoints - ingress from runtime SG on 443"
  vpc_id      = local.vpc_id

  tags = merge(local.tags, {
    Name = "${local.name_prefix}-vpce-sg"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_egress_rule" "agent_runtime_to_endpoints" {
  count = local.create_agent_security_groups ? 1 : 0

  security_group_id            = aws_security_group.agent_runtime[0].id
  description                  = "HTTPS to VPC endpoints"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.agent_endpoints[0].id
}

resource "aws_vpc_security_group_ingress_rule" "agent_endpoints_from_runtime" {
  count = local.create_agent_security_groups ? 1 : 0

  security_group_id            = aws_security_group.agent_endpoints[0].id
  description                  = "HTTPS from runtime"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.agent_runtime[0].id
}

locals {
  should_create_endpoints = var.create_vpc_endpoints && var.existing_vpc_id != ""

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
