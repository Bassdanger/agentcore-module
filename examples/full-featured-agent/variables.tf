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

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "container_uri" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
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
