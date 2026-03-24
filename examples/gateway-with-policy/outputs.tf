output "agent_runtime_arn" {
  value = module.agentcore.agent_runtime_arn
}

output "gateway_arn" {
  value = module.agentcore.gateway_arn
}

output "gateway_url" {
  value = module.agentcore.gateway_url
}

output "policy_engine_arn" {
  value = module.agentcore.policy_engine_arn
}

output "cedar_policy_names" {
  value = module.agentcore.cedar_policy_names
}
