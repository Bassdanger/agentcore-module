variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "name_prefix" {
  type = string
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "orchestrator_container_uri" {
  description = "ECR container image URI for the orchestrator agent."
  type        = string
}

variable "specialist_container_uri" {
  description = "ECR container image URI for the specialist agent."
  type        = string
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "existing_vpc_id" {
  description = "Existing VPC shared by both agents."
  type        = string
}

variable "existing_vpc_cidr_blocks" {
  description = "Two CIDR strings for the VPC (primary + secondary, or repeat the sole CIDR twice)."
  type        = list(string)
}

variable "existing_private_subnet_ids" {
  description = "Exactly two private subnet IDs."
  type        = list(string)
}

variable "existing_runtime_security_group_id" {
  description = "Security group for agent runtime ENIs (shared)."
  type        = string
}

variable "existing_endpoint_security_group_id" {
  description = "Security group for interface VPC endpoints (created once by the specialist module)."
  type        = string
}
