# -----------------------------------------------------------------------------
# AgentCore Browser Tool
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_browser" "this" {
  count = var.create_browser ? 1 : 0

  name        = coalesce(var.browser_name, "${local.name_prefix_snake}_browser")
  description = var.browser_description

  network_configuration {
    network_mode = "PUBLIC"
  }

  tags = local.tags
}

# -----------------------------------------------------------------------------
# AgentCore Code Interpreter
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_code_interpreter" "this" {
  count = var.create_code_interpreter ? 1 : 0

  name        = coalesce(var.code_interpreter_name, "${local.name_prefix_snake}_code_interpreter")
  description = var.code_interpreter_description

  network_configuration {
    network_mode = "PUBLIC"
  }

  tags = local.tags
}
