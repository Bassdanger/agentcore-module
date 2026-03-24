output "orchestrator_runtime_arn" {
  value = module.orchestrator.agent_runtime_arn
}

output "orchestrator_endpoint_arn" {
  value = module.orchestrator.runtime_endpoint_arn
}

output "specialist_runtime_arn" {
  value = module.specialist.agent_runtime_arn
}

output "specialist_endpoint_arn" {
  value = module.specialist.runtime_endpoint_arn
}

output "vpc_id" {
  value = module.specialist.vpc_id
}
