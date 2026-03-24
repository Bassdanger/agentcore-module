# -----------------------------------------------------------------------------
# VPC Interface Endpoints (PrivateLink) — existing VPC only
#
# This branch expects a pre-provisioned VPC with two private subnets, two VPC
# CIDR associations, runtime and endpoint security groups, and (when needed) an
# S3 gateway endpoint on your private route tables.
# -----------------------------------------------------------------------------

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
