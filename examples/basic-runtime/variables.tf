variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "name_prefix" {
  description = "Prefix for all resource names."
  type        = string
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"
}

variable "container_uri" {
  description = "ECR container image URI for the agent runtime."
  type        = string
}

variable "tags" {
  description = "Additional tags."
  type        = map(string)
  default     = {}
}

variable "existing_vpc_id" {
  description = "Existing VPC ID."
  type        = string
}

variable "existing_vpc_cidr_blocks" {
  description = "Two CIDR strings for the VPC (primary + secondary, or repeat the sole CIDR twice)."
  type        = list(string)
}

variable "existing_private_subnet_ids" {
  description = "Exactly two private subnet IDs in the VPC."
  type        = list(string)
}

variable "existing_runtime_security_group_id" {
  description = "Optional. Security group for runtime ENIs; omit with existing_endpoint_security_group_id to let the module create both."
  type        = string
  default     = null
}

variable "existing_endpoint_security_group_id" {
  description = "Optional. Security group for interface VPC endpoints; omit with existing_runtime_security_group_id to let the module create both."
  type        = string
  default     = null
}
