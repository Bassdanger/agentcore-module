# -----------------------------------------------------------------------------
# CloudWatch Log Groups – AgentCore resources
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "runtime" {
  count = var.create_runtime ? 1 : 0

  name              = "/aws/bedrock-agentcore/${coalesce(var.runtime_name, "${local.name_prefix}-runtime")}"
  retention_in_days = var.log_retention_days
  kms_key_id        = local.kms_key_arn

  tags = local.tags
}

resource "aws_cloudwatch_log_group" "gateway" {
  count = var.create_gateway ? 1 : 0

  name              = "/aws/bedrock-agentcore/${coalesce(var.gateway_name, "${local.name_prefix}-gateway")}"
  retention_in_days = var.log_retention_days
  kms_key_id        = local.kms_key_arn

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Runtime – Vended Log Delivery (APPLICATION_LOGS → CloudWatch)
# -----------------------------------------------------------------------------

locals {
  runtime_log_delivery  = var.create_runtime && var.enable_runtime_log_delivery
  runtime_tracing       = var.create_runtime && var.enable_runtime_tracing
  identity_log_delivery = var.create_identity && var.enable_identity_log_delivery
  identity_tracing      = var.create_identity && var.enable_identity_tracing
}

resource "aws_cloudwatch_log_group" "runtime_vended_logs" {
  count = local.runtime_log_delivery ? 1 : 0

  name = coalesce(
    var.runtime_log_delivery_log_group_name,
    "/aws/vendedlogs/bedrock-agentcore/runtime/APPLICATION_LOGS/${aws_bedrockagentcore_agent_runtime.this[0].agent_runtime_id}"
  )
  retention_in_days = var.log_retention_days
  kms_key_id        = local.kms_key_arn

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery_source" "runtime_logs" {
  count = local.runtime_log_delivery ? 1 : 0

  name         = "${local.name_prefix}-runtime-logs-source"
  log_type     = "APPLICATION_LOGS"
  resource_arn = aws_bedrockagentcore_agent_runtime.this[0].agent_runtime_arn

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery_destination" "runtime_logs" {
  count = local.runtime_log_delivery ? 1 : 0

  name = "${local.name_prefix}-runtime-logs-dest"

  delivery_destination_configuration {
    destination_resource_arn = aws_cloudwatch_log_group.runtime_vended_logs[0].arn
  }

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery" "runtime_logs" {
  count = local.runtime_log_delivery ? 1 : 0

  delivery_source_name     = aws_cloudwatch_log_delivery_source.runtime_logs[0].name
  delivery_destination_arn = aws_cloudwatch_log_delivery_destination.runtime_logs[0].arn

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Runtime – Trace Delivery (TRACES → X-Ray / CloudWatch Transaction Search)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_log_delivery_source" "runtime_traces" {
  count = local.runtime_tracing ? 1 : 0

  name         = "${local.name_prefix}-runtime-traces-source"
  log_type     = "TRACES"
  resource_arn = aws_bedrockagentcore_agent_runtime.this[0].agent_runtime_arn

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery_destination" "runtime_traces" {
  count = local.runtime_tracing ? 1 : 0

  name                      = "${local.name_prefix}-runtime-traces-dest"
  delivery_destination_type = "XRAY"

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery" "runtime_traces" {
  count = local.runtime_tracing ? 1 : 0

  delivery_source_name     = aws_cloudwatch_log_delivery_source.runtime_traces[0].name
  delivery_destination_arn = aws_cloudwatch_log_delivery_destination.runtime_traces[0].arn

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Identity – Vended Log Delivery (APPLICATION_LOGS → CloudWatch)
# Workload identity observability is managed at the associated resource level.
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "identity_vended_logs" {
  count = local.identity_log_delivery ? 1 : 0

  name = coalesce(
    var.identity_log_delivery_log_group_name,
    "/aws/vendedlogs/bedrock-agentcore/identity/APPLICATION_LOGS/${awscc_bedrockagentcore_workload_identity.this[0].id}"
  )
  retention_in_days = var.log_retention_days
  kms_key_id        = local.kms_key_arn

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery_source" "identity_logs" {
  count = local.identity_log_delivery ? 1 : 0

  name         = "${local.name_prefix}-identity-logs-source"
  log_type     = "APPLICATION_LOGS"
  resource_arn = awscc_bedrockagentcore_workload_identity.this[0].workload_identity_arn

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery_destination" "identity_logs" {
  count = local.identity_log_delivery ? 1 : 0

  name = "${local.name_prefix}-identity-logs-dest"

  delivery_destination_configuration {
    destination_resource_arn = aws_cloudwatch_log_group.identity_vended_logs[0].arn
  }

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery" "identity_logs" {
  count = local.identity_log_delivery ? 1 : 0

  delivery_source_name     = aws_cloudwatch_log_delivery_source.identity_logs[0].name
  delivery_destination_arn = aws_cloudwatch_log_delivery_destination.identity_logs[0].arn

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Identity – Trace Delivery (TRACES → X-Ray / CloudWatch Transaction Search)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_log_delivery_source" "identity_traces" {
  count = local.identity_tracing ? 1 : 0

  name         = "${local.name_prefix}-identity-traces-source"
  log_type     = "TRACES"
  resource_arn = awscc_bedrockagentcore_workload_identity.this[0].workload_identity_arn

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery_destination" "identity_traces" {
  count = local.identity_tracing ? 1 : 0

  name                      = "${local.name_prefix}-identity-traces-dest"
  delivery_destination_type = "XRAY"

  tags = local.tags
}

resource "aws_cloudwatch_log_delivery" "identity_traces" {
  count = local.identity_tracing ? 1 : 0

  delivery_source_name     = aws_cloudwatch_log_delivery_source.identity_traces[0].name
  delivery_destination_arn = aws_cloudwatch_log_delivery_destination.identity_traces[0].arn

  tags = local.tags
}
