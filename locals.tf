locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.id
  partition  = data.aws_partition.current.partition
  dns_suffix = data.aws_partition.current.dns_suffix

  name_prefix       = var.name_prefix
  name_prefix_snake = replace(var.name_prefix, "-", "_")

  vpc_id             = var.existing_vpc_id
  private_subnet_ids = var.existing_private_subnet_ids
  vpc_cidr_block     = var.existing_vpc_cidr_blocks[0]

  create_agent_security_groups = (
    var.existing_runtime_security_group_id == null && var.existing_endpoint_security_group_id == null
  )

  runtime_sg_id = local.create_agent_security_groups ? aws_security_group.agent_runtime[0].id : var.existing_runtime_security_group_id

  endpoint_sg_id = local.create_agent_security_groups ? aws_security_group.agent_endpoints[0].id : var.existing_endpoint_security_group_id

  kms_key_arn = var.create_kms_key ? aws_kms_key.this[0].arn : var.existing_kms_key_arn
  has_kms_key = var.create_kms_key || var.existing_kms_key_arn != null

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
