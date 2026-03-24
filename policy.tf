# -----------------------------------------------------------------------------
# AgentCore Policy Engine (via awscc provider)
# -----------------------------------------------------------------------------

resource "awscc_bedrockagentcore_policy_engine" "this" {
  count = var.create_policy_engine ? 1 : 0

  name        = coalesce(var.policy_engine_name, "${local.name_prefix_snake}_policy_engine")
  description = var.policy_engine_description

  encryption_key_arn = local.kms_key_arn

  tags = [for k, v in local.tags : { key = k, value = v }]
}

# -----------------------------------------------------------------------------
# Cedar Policies
# -----------------------------------------------------------------------------

resource "awscc_bedrockagentcore_policy" "this" {
  count = var.create_policy_engine ? length(var.cedar_policies) : 0

  policy_engine_id = awscc_bedrockagentcore_policy_engine.this[0].policy_engine_id
  name             = var.cedar_policies[count.index].name
  description      = var.cedar_policies[count.index].description

  definition = {
    cedar = {
      statement = var.cedar_policies[count.index].cedar_statement
    }
  }

  depends_on = [awscc_bedrockagentcore_policy_engine.this]
}
