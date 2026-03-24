# -----------------------------------------------------------------------------
# Basic Runtime Example
#
# Deploys a single AgentCore agent runtime into an existing VPC (two private
# subnets and two VPC CIDR values) with KMS, ECR, IAM, and optional interface
# endpoints managed by the module.
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.18.0"
    }
    awscc = {
      source  = "hashicorp/awscc"
      version = ">= 1.73.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

provider "awscc" {
  region = var.aws_region
}

module "agentcore" {
  source = "../../"

  name_prefix = var.name_prefix
  environment = var.environment

  # Existing VPC only (two private subnets, two VPC CIDR strings)
  create_vpc_endpoints                = true
  existing_vpc_id                     = var.existing_vpc_id
  existing_vpc_cidr_blocks            = var.existing_vpc_cidr_blocks
  existing_private_subnet_ids         = var.existing_private_subnet_ids
  existing_runtime_security_group_id  = var.existing_runtime_security_group_id
  existing_endpoint_security_group_id = var.existing_endpoint_security_group_id

  # Runtime
  create_runtime          = true
  create_runtime_endpoint = true
  runtime_container_uri   = var.container_uri

  ecr_image_tag_mutability = "MUTABLE"

  # Disable optional features
  create_gateway          = false
  create_memory           = false
  create_browser          = false
  create_code_interpreter = false
  create_policy_engine    = false
  create_identity         = false

  tags = var.tags
}
