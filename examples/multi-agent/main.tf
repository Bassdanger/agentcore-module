# -----------------------------------------------------------------------------
# Multi-Agent Example
#
# Deploys a specialist agent and an orchestrator agent. The orchestrator
# delegates technical questions to the specialist via invoke_agent_runtime,
# demonstrating agent-to-agent (A2A) communication on AgentCore.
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

# -----------------------------------------------------------------------------
# Specialist Agent (deployed first — no dependencies on orchestrator)
# -----------------------------------------------------------------------------

module "specialist" {
  source = "../../"

  name_prefix = "${var.name_prefix}-spec"
  environment = var.environment

  create_vpc                          = var.existing_vpc_id == null
  create_vpc_endpoints                = var.existing_vpc_id == null
  vpc_cidr                            = var.vpc_cidr
  vpc_az_count                        = 2
  existing_vpc_id                     = var.existing_vpc_id
  existing_vpc_cidr_block             = var.existing_vpc_cidr_block
  existing_private_subnet_ids         = var.existing_private_subnet_ids
  existing_runtime_security_group_id  = var.existing_runtime_security_group_id
  existing_endpoint_security_group_id = var.existing_endpoint_security_group_id

  create_runtime          = true
  create_runtime_endpoint = true
  runtime_container_uri   = var.specialist_container_uri

  ecr_image_tag_mutability = "MUTABLE"

  runtime_environment_variables = {
    AGENT_ROLE = "specialist"
  }

  create_gateway          = false
  create_memory           = false
  create_browser          = false
  create_code_interpreter = false
  create_policy_engine    = false
  create_identity         = false

  tags = merge(var.tags, { AgentRole = "specialist" })
}

# -----------------------------------------------------------------------------
# Orchestrator Agent (depends on specialist for runtime ARN)
# -----------------------------------------------------------------------------

module "orchestrator" {
  source = "../../"

  name_prefix = "${var.name_prefix}-orch"
  environment = var.environment

  create_vpc           = false
  create_vpc_endpoints = false
  existing_vpc_id                     = module.specialist.vpc_id
  existing_vpc_cidr_block             = var.existing_vpc_cidr_block != null ? var.existing_vpc_cidr_block : var.vpc_cidr
  existing_private_subnet_ids         = module.specialist.private_subnet_ids
  existing_runtime_security_group_id  = module.specialist.runtime_security_group_id
  existing_endpoint_security_group_id = module.specialist.endpoint_security_group_id

  create_kms_key       = false
  existing_kms_key_arn = module.specialist.kms_key_arn

  create_runtime          = true
  create_runtime_endpoint = true
  runtime_container_uri   = var.orchestrator_container_uri

  create_ecr = false

  runtime_environment_variables = {
    AGENT_ROLE              = "orchestrator"
    SPECIALIST_RUNTIME_ARN  = module.specialist.agent_runtime_arn
  }

  create_gateway          = false
  create_memory           = false
  create_browser          = false
  create_code_interpreter = false
  create_policy_engine    = false
  create_identity         = false

  tags = merge(var.tags, { AgentRole = "orchestrator" })
}

# -----------------------------------------------------------------------------
# IAM: Allow orchestrator to invoke the specialist runtime
# -----------------------------------------------------------------------------

resource "aws_iam_role_policy" "orchestrator_invoke_specialist" {
  name = "invoke-specialist-runtime"
  role = module.orchestrator.agent_runtime_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "InvokeSpecialist"
        Effect = "Allow"
        Action = [
          "bedrock-agentcore:InvokeAgentRuntime",
        ]
        Resource = "${module.specialist.agent_runtime_arn}*"
      },
    ]
  })
}
