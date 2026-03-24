# -----------------------------------------------------------------------------
# Basic Runtime Example
#
# Deploys a single AgentCore agent runtime in a private VPC with all required
# supporting infrastructure (KMS, ECR, IAM).
# Supports either creating a new VPC or using an existing one.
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

  # VPC -- use existing or create new
  create_vpc                          = var.existing_vpc_id == null
  create_vpc_endpoints                = var.existing_vpc_id == null
  vpc_cidr                            = var.vpc_cidr
  vpc_az_count                        = 2
  existing_vpc_id                     = var.existing_vpc_id
  existing_vpc_cidr_block             = var.existing_vpc_cidr_block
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
