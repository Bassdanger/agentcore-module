# -----------------------------------------------------------------------------
# VPC
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = "ID of the VPC."
  value       = local.vpc_id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = local.private_subnet_ids
}

output "vpc_cidr_blocks" {
  description = "CIDR blocks supplied for the existing VPC (two entries)."
  value       = var.existing_vpc_cidr_blocks
}

output "runtime_security_group_id" {
  description = "ID of the runtime security group."
  value       = local.runtime_sg_id
}

output "endpoint_security_group_id" {
  description = "ID of the VPC endpoints security group."
  value       = local.endpoint_sg_id
}

# -----------------------------------------------------------------------------
# KMS
# -----------------------------------------------------------------------------

output "kms_key_arn" {
  description = "ARN of the KMS key used for encryption."
  value       = local.kms_key_arn
}

output "kms_key_alias" {
  description = "Alias of the KMS key."
  value       = var.create_kms_key ? aws_kms_alias.this[0].name : null
}

# -----------------------------------------------------------------------------
# ECR
# -----------------------------------------------------------------------------

output "ecr_repository_url" {
  description = "URL of the ECR repository."
  value       = var.create_ecr ? aws_ecr_repository.this[0].repository_url : null
}

output "ecr_repository_arn" {
  description = "ARN of the ECR repository."
  value       = var.create_ecr ? aws_ecr_repository.this[0].arn : null
}

# -----------------------------------------------------------------------------
# Agent Runtime
# -----------------------------------------------------------------------------

output "agent_runtime_id" {
  description = "ID of the AgentCore agent runtime."
  value       = var.create_runtime ? aws_bedrockagentcore_agent_runtime.this[0].agent_runtime_id : null
}

output "agent_runtime_arn" {
  description = "ARN of the AgentCore agent runtime."
  value       = var.create_runtime ? aws_bedrockagentcore_agent_runtime.this[0].agent_runtime_arn : null
}

output "agent_runtime_role_arn" {
  description = "ARN of the IAM role used by the agent runtime."
  value       = local.runtime_role_arn
}

output "agent_runtime_role_name" {
  description = "Name of the IAM role used by the agent runtime."
  value       = var.create_runtime ? aws_iam_role.runtime[0].name : null
}

# -----------------------------------------------------------------------------
# Runtime Endpoint
# -----------------------------------------------------------------------------

output "runtime_endpoint_arn" {
  description = "ARN of the runtime endpoint."
  value       = var.create_runtime && var.create_runtime_endpoint ? aws_bedrockagentcore_agent_runtime_endpoint.this[0].agent_runtime_endpoint_arn : null
}

# -----------------------------------------------------------------------------
# Gateway
# -----------------------------------------------------------------------------

output "gateway_id" {
  description = "ID of the AgentCore gateway."
  value       = var.create_gateway ? aws_bedrockagentcore_gateway.this[0].gateway_id : null
}

output "gateway_arn" {
  description = "ARN of the AgentCore gateway."
  value       = var.create_gateway ? aws_bedrockagentcore_gateway.this[0].gateway_arn : null
}

output "gateway_url" {
  description = "URL of the AgentCore gateway."
  value       = var.create_gateway ? aws_bedrockagentcore_gateway.this[0].gateway_url : null
}

output "gateway_role_arn" {
  description = "ARN of the IAM role used by the gateway."
  value       = local.gateway_role_arn
}

output "gateway_target_ids" {
  description = "IDs of the gateway targets."
  value       = var.create_gateway ? aws_bedrockagentcore_gateway_target.this[*].target_id : []
}

# -----------------------------------------------------------------------------
# Memory
# -----------------------------------------------------------------------------

output "memory_id" {
  description = "ID of the AgentCore memory resource."
  value       = var.create_memory ? aws_bedrockagentcore_memory.this[0].id : null
}

output "memory_arn" {
  description = "ARN of the AgentCore memory resource."
  value       = var.create_memory ? aws_bedrockagentcore_memory.this[0].arn : null
}

# -----------------------------------------------------------------------------
# Tools
# -----------------------------------------------------------------------------

output "browser_id" {
  description = "ID of the AgentCore browser tool."
  value       = var.create_browser ? aws_bedrockagentcore_browser.this[0].browser_id : null
}

output "code_interpreter_id" {
  description = "ID of the AgentCore code interpreter."
  value       = var.create_code_interpreter ? aws_bedrockagentcore_code_interpreter.this[0].code_interpreter_id : null
}

# -----------------------------------------------------------------------------
# Identity
# -----------------------------------------------------------------------------

output "workload_identity_arn" {
  description = "ARN of the workload identity."
  value       = var.create_identity ? awscc_bedrockagentcore_workload_identity.this[0].workload_identity_arn : null
}

output "oauth2_credential_provider_names" {
  description = "Names of the OAuth2 credential providers."
  value       = var.create_identity ? aws_bedrockagentcore_oauth2_credential_provider.this[*].name : []
}

output "apikey_credential_provider_names" {
  description = "Names of the API key credential providers."
  value       = var.create_identity ? aws_bedrockagentcore_api_key_credential_provider.this[*].name : []
}

# -----------------------------------------------------------------------------
# Log Delivery & Tracing (Observability)
# -----------------------------------------------------------------------------

output "runtime_log_delivery_arn" {
  description = "ARN of the CloudWatch log delivery for the runtime (APPLICATION_LOGS)."
  value       = local.runtime_log_delivery ? aws_cloudwatch_log_delivery.runtime_logs[0].arn : null
}

output "runtime_log_delivery_log_group_name" {
  description = "CloudWatch log group name receiving runtime vended logs."
  value       = local.runtime_log_delivery ? aws_cloudwatch_log_group.runtime_vended_logs[0].name : null
}

output "runtime_trace_delivery_arn" {
  description = "ARN of the trace delivery for the runtime (TRACES → X-Ray)."
  value       = local.runtime_tracing ? aws_cloudwatch_log_delivery.runtime_traces[0].arn : null
}

output "identity_log_delivery_arn" {
  description = "ARN of the CloudWatch log delivery for the workload identity (APPLICATION_LOGS)."
  value       = local.identity_log_delivery ? aws_cloudwatch_log_delivery.identity_logs[0].arn : null
}

output "identity_log_delivery_log_group_name" {
  description = "CloudWatch log group name receiving identity vended logs."
  value       = local.identity_log_delivery ? aws_cloudwatch_log_group.identity_vended_logs[0].name : null
}

output "identity_trace_delivery_arn" {
  description = "ARN of the trace delivery for the workload identity (TRACES → X-Ray)."
  value       = local.identity_tracing ? aws_cloudwatch_log_delivery.identity_traces[0].arn : null
}

# -----------------------------------------------------------------------------
# Policy Engine
# -----------------------------------------------------------------------------

output "policy_engine_id" {
  description = "ID of the policy engine."
  value       = var.create_policy_engine ? awscc_bedrockagentcore_policy_engine.this[0].policy_engine_id : null
}

output "policy_engine_arn" {
  description = "ARN of the policy engine."
  value       = var.create_policy_engine ? awscc_bedrockagentcore_policy_engine.this[0].policy_engine_arn : null
}

output "cedar_policy_names" {
  description = "Names of the Cedar policies."
  value       = var.create_policy_engine ? awscc_bedrockagentcore_policy.this[*].name : []
}
