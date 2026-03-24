# -----------------------------------------------------------------------------
# Full-Featured Agent Example
#
# Deploys a complete AgentCore stack with all features enabled:
#   - Agent runtime + endpoint in a private VPC
#   - MCP Gateway with a Lambda target
#   - Memory with SEMANTIC strategy
#   - Browser tool + Code interpreter
#   - Policy engine with Cedar policies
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
# Sample Lambda for gateway target
# -----------------------------------------------------------------------------

data "aws_iam_policy_document" "lambda_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name_prefix        = "${var.name_prefix}-lambda-"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
  tags               = var.tags
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

data "archive_file" "search_tool" {
  type        = "zip"
  output_path = "${path.module}/.build/search_tool.zip"

  source {
    content  = <<-PYTHON
import json

def handler(event, context):
    body = json.loads(event.get("body", "{}"))
    query = body.get("query", "")
    return {
        "statusCode": 200,
        "body": json.dumps({
            "query": query,
            "results": [
                {"title": "Result 1 for " + query, "url": "https://example.com/1"},
                {"title": "Result 2 for " + query, "url": "https://example.com/2"},
            ]
        })
    }
PYTHON
    filename = "handler.py"
  }
}

resource "aws_lambda_function" "search_tool" {
  function_name    = "${var.name_prefix}-search-tool"
  role             = aws_iam_role.lambda.arn
  handler          = "handler.handler"
  runtime          = "python3.13"
  filename         = data.archive_file.search_tool.output_path
  source_code_hash = data.archive_file.search_tool.output_base64sha256
  timeout          = 30
  tags             = var.tags
}

# -----------------------------------------------------------------------------
# AgentCore Module - all features enabled
# -----------------------------------------------------------------------------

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

  # Gateway
  create_gateway          = true
  gateway_authorizer_type = "AWS_IAM"

  gateway_targets = [
    {
      name             = "search-tool"
      description      = "Search tool that returns web results"
      lambda_arn       = aws_lambda_function.search_tool.arn
      tool_name        = "search"
      tool_description = "Search the web for information"
    }
  ]

  # Memory
  create_memory            = true
  memory_event_expiry_days = 30

  memory_strategies = [
    {
      name = "semantic"
      type = "SEMANTIC"
    },
  ]

  # Tools (disabled due to IAM constraints — enable when permissions are available)
  create_browser          = false
  create_code_interpreter = false

  # Policy Engine (Cedar policies created separately below)
  create_policy_engine       = true
  gateway_policy_engine_mode = "ENFORCE"

  # Disable identity for simplicity
  create_identity = false

  log_retention_days = 30

  tags = var.tags
}

# -----------------------------------------------------------------------------
# Cedar Policy - created outside module to reference gateway ARN
# -----------------------------------------------------------------------------

resource "awscc_bedrockagentcore_policy" "allow_search" {
  policy_engine_id = module.agentcore.policy_engine_id
  name             = "allow_search_tool"
  description      = "Allow all principals to invoke the search tool"
  validation_mode  = "IGNORE_ALL_FINDINGS"

  definition = {
    cedar = {
      statement = <<-CEDAR
        permit(
          principal,
          action == AgentCore::Action::"search-tool___search",
          resource == AgentCore::Gateway::"${module.agentcore.gateway_arn}"
        ) when {
          context has input
        };
      CEDAR
    }
  }
}
