locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.id
  partition  = data.aws_partition.current.partition
  dns_suffix = data.aws_partition.current.dns_suffix

  name_prefix       = var.name_prefix
  name_prefix_snake = replace(var.name_prefix, "-", "_")
  azs         = slice(data.aws_availability_zones.available.names, 0, var.vpc_az_count)

  vpc_id             = var.create_vpc ? aws_vpc.this[0].id : var.existing_vpc_id
  private_subnet_ids = var.create_vpc ? aws_subnet.private[*].id : var.existing_private_subnet_ids
  vpc_cidr_block     = var.create_vpc ? aws_vpc.this[0].cidr_block : var.existing_vpc_cidr_block

  runtime_sg_id  = var.create_vpc ? aws_security_group.runtime[0].id : var.existing_runtime_security_group_id
  endpoint_sg_id = var.create_vpc ? aws_security_group.endpoints[0].id : var.existing_endpoint_security_group_id

  kms_key_arn     = var.create_kms_key ? aws_kms_key.this[0].arn : var.existing_kms_key_arn
  has_kms_key     = var.create_kms_key || var.existing_kms_key_arn != null

  runtime_role_arn = var.create_runtime ? aws_iam_role.runtime[0].arn : null
  gateway_role_arn = var.create_gateway ? aws_iam_role.gateway[0].arn : null

  tags = merge(
    {
      "ManagedBy"   = "Terraform"
      "Module"      = "agentcore"
      "Environment" = var.environment
    },
    var.tags,
  )
}
