# -----------------------------------------------------------------------------
# AgentCore Agent Runtime
# -----------------------------------------------------------------------------

locals {
  runtime_container_uri = coalesce(
    var.runtime_container_uri,
    var.create_ecr ? "${aws_ecr_repository.this[0].repository_url}:${var.runtime_container_tag}" : null
  )
}

resource "aws_bedrockagentcore_agent_runtime" "this" {
  count = var.create_runtime ? 1 : 0

  agent_runtime_name = coalesce(var.runtime_name, "${local.name_prefix_snake}_runtime")
  role_arn           = aws_iam_role.runtime[0].arn

  agent_runtime_artifact {
    container_configuration {
      container_uri = local.runtime_container_uri
    }
  }

  network_configuration {
    network_mode = "VPC"
    network_mode_config {
      subnets         = local.private_subnet_ids
      security_groups = [local.runtime_sg_id]
    }
  }

  environment_variables = length(var.runtime_environment_variables) > 0 ? var.runtime_environment_variables : null

  dynamic "authorizer_configuration" {
    for_each = var.runtime_authorizer_configuration != null ? [var.runtime_authorizer_configuration] : []
    content {
      custom_jwt_authorizer {
        discovery_url    = authorizer_configuration.value.discovery_url
        allowed_audience = authorizer_configuration.value.allowed_audience
      }
    }
  }

  tags = local.tags
}

# -----------------------------------------------------------------------------
# AgentCore Runtime Endpoint
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_agent_runtime_endpoint" "this" {
  count = var.create_runtime && var.create_runtime_endpoint ? 1 : 0

  name             = coalesce(var.runtime_endpoint_name, "${local.name_prefix_snake}_endpoint")
  agent_runtime_id = aws_bedrockagentcore_agent_runtime.this[0].agent_runtime_id

  tags = local.tags
}
