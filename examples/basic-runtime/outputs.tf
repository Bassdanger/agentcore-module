output "agent_runtime_arn" {
  description = "ARN of the deployed agent runtime."
  value       = module.agentcore.agent_runtime_arn
}

output "runtime_endpoint_arn" {
  description = "ARN of the runtime endpoint."
  value       = module.agentcore.runtime_endpoint_arn
}

output "ecr_repository_url" {
  description = "ECR repository URL for pushing agent images."
  value       = module.agentcore.ecr_repository_url
}

output "vpc_id" {
  description = "VPC ID."
  value       = module.agentcore.vpc_id
}
