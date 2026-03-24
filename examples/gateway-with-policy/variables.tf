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

variable "vpc_cidr" {
  description = "VPC CIDR block."
  type        = string
  default     = "10.0.0.0/16"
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

# --- Existing VPC support ---

variable "existing_vpc_id" {
  type    = string
  default = null
}

variable "existing_vpc_cidr_block" {
  type    = string
  default = null
}

variable "existing_private_subnet_ids" {
  type    = list(string)
  default = []
}

variable "existing_runtime_security_group_id" {
  type    = string
  default = null
}

variable "existing_endpoint_security_group_id" {
  type    = string
  default = null
}
