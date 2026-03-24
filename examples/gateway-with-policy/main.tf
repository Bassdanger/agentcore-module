# -----------------------------------------------------------------------------
# Gateway with Policy Engine Example
#
# Demonstrates the AgentCore Policy Engine feature using Cedar policies to
# control agent-to-tool interactions. Supports using an existing VPC.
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
# Sample Lambda function for the gateway target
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

data "archive_file" "weather_tool" {
  type        = "zip"
  output_path = "${path.module}/.build/weather_tool.zip"

  source {
    content  = <<-PYTHON
import json

def handler(event, context):
    """Sample weather tool that returns mock weather data."""
    body = json.loads(event.get("body", "{}"))
    location = body.get("location", "Unknown")

    return {
        "statusCode": 200,
        "body": json.dumps({
            "location": location,
            "temperature": "72F",
            "condition": "Sunny",
            "humidity": "45%"
        })
    }
PYTHON
    filename = "handler.py"
  }
}

resource "aws_lambda_function" "weather_tool" {
  function_name    = "${var.name_prefix}-weather-tool"
  role             = aws_iam_role.lambda.arn
  handler          = "handler.handler"
  runtime          = "python3.13"
  filename         = data.archive_file.weather_tool.output_path
  source_code_hash = data.archive_file.weather_tool.output_base64sha256
  timeout          = 30

  tags = var.tags
}

# -----------------------------------------------------------------------------
# AgentCore Module - Gateway + Policy Engine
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

  # Runtime with the agent container
  create_runtime          = true
  create_runtime_endpoint = true
  runtime_container_uri   = var.container_uri

  ecr_image_tag_mutability = "MUTABLE"

  # Gateway with IAM auth
  create_gateway          = true
  gateway_authorizer_type = "AWS_IAM"
  gateway_exception_level = "DEBUG"

  gateway_targets = [
    {
      name             = "weather-tool"
      description      = "Returns weather data for a given location"
      lambda_arn       = aws_lambda_function.weather_tool.arn
      tool_name        = "get_weather"
      tool_description = "Get weather for a location"
    }
  ]

  # Policy Engine (Cedar policies created separately below to reference gateway ID)
  create_policy_engine       = true
  gateway_policy_engine_mode = "ENFORCE"

  # Disable other features
  create_memory           = false
  create_browser          = false
  create_code_interpreter = false
  create_identity         = false

  tags = var.tags
}

# -----------------------------------------------------------------------------
# Cedar Policies - created outside the module to reference the gateway ID
# -----------------------------------------------------------------------------

resource "awscc_bedrockagentcore_policy" "allow_weather_tool" {
  policy_engine_id = module.agentcore.policy_engine_id
  name             = "allow_weather_tool"
  description      = "Allow all principals to invoke the weather tool target"
  validation_mode  = "IGNORE_ALL_FINDINGS"

  definition = {
    cedar = {
      statement = <<-CEDAR
        permit(
          principal,
          action == AgentCore::Action::"weather-tool___get_weather",
          resource == AgentCore::Gateway::"${module.agentcore.gateway_arn}"
        ) when {
          context has input
        };
      CEDAR
    }
  }
}

resource "awscc_bedrockagentcore_policy" "deny_restricted_locations" {
  policy_engine_id = module.agentcore.policy_engine_id
  name             = "deny_restricted_locations"
  description      = "Deny weather lookups for restricted locations"
  validation_mode  = "IGNORE_ALL_FINDINGS"

  definition = {
    cedar = {
      statement = <<-CEDAR
        forbid(
          principal,
          action == AgentCore::Action::"weather-tool___get_weather",
          resource == AgentCore::Gateway::"${module.agentcore.gateway_arn}"
        ) when {
          context has input && context.input has location && context.input.location == "classified-base"
        };
      CEDAR
    }
  }
}
