# -----------------------------------------------------------------------------
# AgentCore Gateway (MCP)
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_gateway" "this" {
  count = var.create_gateway ? 1 : 0

  name            = coalesce(var.gateway_name, "${local.name_prefix}-gateway")
  description     = var.gateway_description
  role_arn        = aws_iam_role.gateway[0].arn
  protocol_type   = var.gateway_protocol_type
  authorizer_type = var.gateway_authorizer_type
  kms_key_arn     = local.kms_key_arn
  exception_level = var.gateway_exception_level

  dynamic "authorizer_configuration" {
    for_each = var.gateway_authorizer_type == "CUSTOM_JWT" && var.gateway_jwt_configuration != null ? [var.gateway_jwt_configuration] : []
    content {
      custom_jwt_authorizer {
        discovery_url    = authorizer_configuration.value.discovery_url
        allowed_audience = authorizer_configuration.value.allowed_audience
      }
    }
  }

  dynamic "interceptor_configuration" {
    for_each = var.gateway_interceptor_lambda_arns
    content {
      interception_points = ["REQUEST"]
      interceptor {
        lambda {
          arn = interceptor_configuration.value
        }
      }
    }
  }

  tags = local.tags

  depends_on = [time_sleep.gateway_iam_propagation]
}

# -----------------------------------------------------------------------------
# Gateway Targets
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_gateway_target" "this" {
  count = var.create_gateway ? length(var.gateway_targets) : 0

  gateway_identifier = aws_bedrockagentcore_gateway.this[0].gateway_id
  name               = var.gateway_targets[count.index].name
  description        = var.gateway_targets[count.index].description

  credential_provider_configuration {
    gateway_iam_role {}
  }

  target_configuration {
    mcp {
      lambda {
        lambda_arn = var.gateway_targets[count.index].lambda_arn

        tool_schema {
          inline_payload {
            name        = var.gateway_targets[count.index].tool_name
            description = var.gateway_targets[count.index].tool_description

            input_schema {
              type = "object"
            }
          }
        }
      }
    }
  }
}
