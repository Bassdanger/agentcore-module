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

variable "container_uri" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "existing_vpc_id" {
  type = string
}

variable "existing_vpc_cidr_blocks" {
  description = "Two CIDR strings for the VPC (primary + secondary, or repeat the sole CIDR twice)."
  type        = list(string)
}

variable "existing_private_subnet_ids" {
  type = list(string)
}

variable "existing_runtime_security_group_id" {
  description = "Optional; omit with existing_endpoint_security_group_id to create both in the VPC."
  type        = string
  default     = null
}

variable "existing_endpoint_security_group_id" {
  description = "Optional; omit with existing_runtime_security_group_id to create both in the VPC."
  type        = string
  default     = null
}
