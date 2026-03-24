# -----------------------------------------------------------------------------
# AgentCore Memory
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_memory" "this" {
  count = var.create_memory ? 1 : 0

  name                  = coalesce(var.memory_name, "${local.name_prefix_snake}_memory")
  encryption_key_arn    = local.kms_key_arn
  event_expiry_duration = var.memory_event_expiry_days

  tags = local.tags

  depends_on = [aws_iam_role.memory]
}

# -----------------------------------------------------------------------------
# Memory Strategies
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_memory_strategy" "this" {
  count = var.create_memory ? length(var.memory_strategies) : 0

  memory_id  = aws_bedrockagentcore_memory.this[0].id
  name       = var.memory_strategies[count.index].name
  type       = var.memory_strategies[count.index].type
  namespaces = length(var.memory_strategies[count.index].namespaces) > 0 ? var.memory_strategies[count.index].namespaces : ["default"]
}
