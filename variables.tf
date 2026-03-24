# -----------------------------------------------------------------------------
# General
# -----------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefix applied to all resource names for namespacing."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{0,30}[a-z0-9]$", var.name_prefix))
    error_message = "name_prefix must be lowercase alphanumeric with hyphens, 2-32 characters."
  }
}

variable "environment" {
  description = "Deployment environment label (e.g. dev, staging, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "tags" {
  description = "Additional tags to apply to all resources."
  type        = map(string)
  default     = {}
}

# -----------------------------------------------------------------------------
# Feature Toggles
# -----------------------------------------------------------------------------

variable "create_vpc_endpoints" {
  description = "Whether to create VPC endpoints. Set to false if endpoints already exist in the VPC."
  type        = bool
  default     = true
}

variable "create_kms_key" {
  description = "Whether to create a new KMS CMK. Set to false to provide your own key ARN."
  type        = bool
  default     = true
}

variable "create_ecr" {
  description = "Whether to create an ECR repository for agent container images."
  type        = bool
  default     = true
}

variable "create_runtime" {
  description = "Whether to create an AgentCore agent runtime."
  type        = bool
  default     = true
}

variable "create_runtime_endpoint" {
  description = "Whether to create an AgentCore runtime endpoint."
  type        = bool
  default     = true
}

variable "create_gateway" {
  description = "Whether to create an AgentCore MCP gateway."
  type        = bool
  default     = false
}

variable "create_memory" {
  description = "Whether to create an AgentCore memory resource."
  type        = bool
  default     = false
}

variable "create_browser" {
  description = "Whether to create an AgentCore browser tool."
  type        = bool
  default     = false
}

variable "create_code_interpreter" {
  description = "Whether to create an AgentCore code interpreter."
  type        = bool
  default     = false
}

variable "create_policy_engine" {
  description = "Whether to create an AgentCore policy engine (requires awscc provider)."
  type        = bool
  default     = false
}

variable "create_identity" {
  description = "Whether to create AgentCore identity resources (workload identity, credential providers)."
  type        = bool
  default     = false
}

# -----------------------------------------------------------------------------
# VPC Configuration (existing VPC only — two private subnets, two VPC CIDR ranges)
# -----------------------------------------------------------------------------

variable "existing_vpc_id" {
  description = "ID of the existing VPC to deploy into."
  type        = string

  validation {
    condition     = var.existing_vpc_id != "" && can(regex("^vpc-", var.existing_vpc_id))
    error_message = "existing_vpc_id must be a non-empty VPC ID (e.g. vpc-0123456789abcdef0)."
  }
}

variable "existing_vpc_cidr_blocks" {
  description = "Exactly two CIDR strings for the VPC. Use the primary and secondary VPC CIDR associations when both exist; if the VPC has only one association, repeat the same CIDR twice for validation."
  type        = list(string)

  validation {
    condition = length(var.existing_vpc_cidr_blocks) == 2 && alltrue([
      for c in var.existing_vpc_cidr_blocks : can(cidrhost(c, 0))
    ])
    error_message = "existing_vpc_cidr_blocks must contain exactly two valid CIDR strings."
  }
}

variable "existing_private_subnet_ids" {
  description = "Exactly two existing private subnet IDs (one per AZ) for interface endpoints and the agent runtime."
  type        = list(string)

  validation {
    condition = length(var.existing_private_subnet_ids) == 2 && alltrue([
      for id in var.existing_private_subnet_ids : can(regex("^subnet-", id))
    ])
    error_message = "existing_private_subnet_ids must contain exactly two subnet IDs (e.g. subnet-...)."
  }
}

variable "existing_runtime_security_group_id" {
  description = "Security group for AgentCore runtime ENIs. Leave null (with existing_endpoint_security_group_id also null) to create a pair of security groups in the VPC automatically."
  type        = string
  default     = null
}

variable "existing_endpoint_security_group_id" {
  description = "Security group for interface VPC endpoints. Leave null (with existing_runtime_security_group_id also null) to create a pair automatically."
  type        = string
  default     = null
}

check "agent_security_groups_consistent" {
  assert {
    condition = (
      var.existing_runtime_security_group_id == null && var.existing_endpoint_security_group_id == null
      ) || (
      var.existing_runtime_security_group_id != null
      && var.existing_endpoint_security_group_id != null
      && var.existing_runtime_security_group_id != ""
      && var.existing_endpoint_security_group_id != ""
      && can(regex("^sg-", var.existing_runtime_security_group_id))
      && can(regex("^sg-", var.existing_endpoint_security_group_id))
    )
    error_message = "Either omit both existing_runtime_security_group_id and existing_endpoint_security_group_id (module creates them), or set both to non-empty sg-... IDs."
  }
}

# -----------------------------------------------------------------------------
# KMS
# -----------------------------------------------------------------------------

variable "existing_kms_key_arn" {
  description = "ARN of an existing KMS key when create_kms_key is false."
  type        = string
  default     = null
}

variable "kms_key_deletion_window" {
  description = "Number of days before the KMS key is deleted after destruction."
  type        = number
  default     = 30

  validation {
    condition     = var.kms_key_deletion_window >= 7 && var.kms_key_deletion_window <= 30
    error_message = "kms_key_deletion_window must be between 7 and 30."
  }
}

# -----------------------------------------------------------------------------
# ECR
# -----------------------------------------------------------------------------

variable "ecr_repository_name" {
  description = "Override name for the ECR repository. Defaults to name_prefix-agent."
  type        = string
  default     = null
}

variable "ecr_image_tag_mutability" {
  description = "Tag mutability setting for the ECR repository."
  type        = string
  default     = "IMMUTABLE"

  validation {
    condition     = contains(["MUTABLE", "IMMUTABLE"], var.ecr_image_tag_mutability)
    error_message = "ecr_image_tag_mutability must be MUTABLE or IMMUTABLE."
  }
}

variable "ecr_max_image_count" {
  description = "Maximum number of images to retain in the ECR lifecycle policy."
  type        = number
  default     = 30
}

# -----------------------------------------------------------------------------
# Agent Runtime
# -----------------------------------------------------------------------------

variable "runtime_name" {
  description = "Override name for the agent runtime. Defaults to name_prefix-runtime."
  type        = string
  default     = null
}

variable "runtime_container_uri" {
  description = "ECR container image URI for the agent runtime. If null, the module ECR repo is referenced."
  type        = string
  default     = null
}

variable "runtime_container_tag" {
  description = "Container image tag to use when runtime_container_uri is not set."
  type        = string
  default     = "latest"
}

variable "runtime_environment_variables" {
  description = "Map of environment variables to set on the agent runtime."
  type        = map(string)
  default     = {}
  sensitive   = true
}

variable "runtime_protocol" {
  description = "Server protocol for the agent runtime (e.g. MCP, HTTP)."
  type        = string
  default     = null
}

variable "runtime_authorizer_type" {
  description = "Authorizer type for the runtime (CUSTOM_JWT or null for default)."
  type        = string
  default     = null
}

variable "runtime_authorizer_configuration" {
  description = "Custom JWT authorizer configuration for the runtime."
  type = object({
    discovery_url    = string
    allowed_audience = list(string)
  })
  default = null
}

# -----------------------------------------------------------------------------
# Runtime Endpoint
# -----------------------------------------------------------------------------

variable "runtime_endpoint_name" {
  description = "Override name for the runtime endpoint. Defaults to name_prefix-endpoint."
  type        = string
  default     = null
}

# -----------------------------------------------------------------------------
# Gateway
# -----------------------------------------------------------------------------

variable "gateway_name" {
  description = "Override name for the gateway. Defaults to name_prefix-gateway."
  type        = string
  default     = null
}

variable "gateway_description" {
  description = "Description for the AgentCore gateway."
  type        = string
  default     = "AgentCore MCP Gateway managed by Terraform"
}

variable "gateway_protocol_type" {
  description = "Protocol type for the gateway."
  type        = string
  default     = "MCP"
}

variable "gateway_authorizer_type" {
  description = "Authorizer type for the gateway (CUSTOM_JWT or AWS_IAM)."
  type        = string
  default     = "AWS_IAM"

  validation {
    condition     = contains(["CUSTOM_JWT", "AWS_IAM"], var.gateway_authorizer_type)
    error_message = "gateway_authorizer_type must be CUSTOM_JWT or AWS_IAM."
  }
}

variable "gateway_jwt_configuration" {
  description = "JWT authorizer configuration for the gateway when using CUSTOM_JWT."
  type = object({
    discovery_url    = string
    allowed_audience = list(string)
  })
  default = null
}

variable "gateway_exception_level" {
  description = "Exception level for the gateway."
  type        = string
  default     = "DEBUG"

  validation {
    condition     = contains(["DEBUG"], var.gateway_exception_level)
    error_message = "gateway_exception_level must be DEBUG."
  }
}

variable "gateway_targets" {
  description = "List of gateway target configurations."
  type = list(object({
    name             = string
    description      = optional(string, "")
    lambda_arn       = string
    tool_name        = string
    tool_description = string
  }))
  default = []
}

variable "gateway_interceptor_lambda_arns" {
  description = "List of Lambda ARNs used as gateway interceptors (max 2)."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.gateway_interceptor_lambda_arns) <= 2
    error_message = "A maximum of 2 gateway interceptors is supported."
  }
}

variable "gateway_policy_engine_arn" {
  description = "ARN of an external policy engine to attach. Ignored when create_policy_engine is true."
  type        = string
  default     = null
}

variable "gateway_policy_engine_mode" {
  description = "Policy engine enforcement mode when a policy engine is attached."
  type        = string
  default     = "ENFORCE"

  validation {
    condition     = contains(["LOG_ONLY", "ENFORCE"], var.gateway_policy_engine_mode)
    error_message = "gateway_policy_engine_mode must be LOG_ONLY or ENFORCE."
  }
}

# -----------------------------------------------------------------------------
# Memory
# -----------------------------------------------------------------------------

variable "memory_name" {
  description = "Override name for the memory resource. Defaults to name_prefix-memory."
  type        = string
  default     = null
}

variable "memory_event_expiry_days" {
  description = "Number of days before memory events expire."
  type        = number
  default     = 90

  validation {
    condition     = var.memory_event_expiry_days >= 7 && var.memory_event_expiry_days <= 365
    error_message = "memory_event_expiry_days must be between 7 and 365."
  }
}

variable "memory_strategies" {
  description = "List of memory strategy configurations."
  type = list(object({
    name          = string
    type          = string
    description   = optional(string, "")
    namespaces    = optional(list(string), [])
    configuration = optional(map(string), {})
  }))
  default = []

  validation {
    condition = alltrue([
      for s in var.memory_strategies : contains(["SEMANTIC", "SUMMARIZATION", "USER_PREFERENCE", "CUSTOM"], s.type)
    ])
    error_message = "Each memory strategy type must be one of: SEMANTIC, SUMMARIZATION, USER_PREFERENCE, CUSTOM."
  }
}

# -----------------------------------------------------------------------------
# Browser Tool
# -----------------------------------------------------------------------------

variable "browser_name" {
  description = "Override name for the browser tool. Defaults to name_prefix-browser."
  type        = string
  default     = null
}

variable "browser_description" {
  description = "Description for the browser tool."
  type        = string
  default     = "AgentCore Browser managed by Terraform"
}

# -----------------------------------------------------------------------------
# Code Interpreter
# -----------------------------------------------------------------------------

variable "code_interpreter_name" {
  description = "Override name for the code interpreter. Defaults to name_prefix-code-interpreter."
  type        = string
  default     = null
}

variable "code_interpreter_description" {
  description = "Description for the code interpreter."
  type        = string
  default     = "AgentCore Code Interpreter managed by Terraform"
}

# -----------------------------------------------------------------------------
# Identity & Credentials
# -----------------------------------------------------------------------------

variable "workload_identity_name" {
  description = "Name for the workload identity resource."
  type        = string
  default     = null
}

variable "oauth2_credential_providers" {
  description = "List of OAuth2 credential provider configurations."
  type = list(object({
    name                       = string
    credential_provider_vendor = string
    client_id                  = string
    client_secret              = string
    issuer_url                 = optional(string, null)
    scopes                     = optional(list(string), [])
  }))
  default   = []
  sensitive = true
}

variable "apikey_credential_providers" {
  description = "List of API key credential provider configurations."
  type = list(object({
    name    = string
    api_key = string
  }))
  default   = []
  sensitive = true
}

# -----------------------------------------------------------------------------
# Policy Engine
# -----------------------------------------------------------------------------

variable "policy_engine_name" {
  description = "Override name for the policy engine. Defaults to name_prefix-policy-engine."
  type        = string
  default     = null
}

variable "policy_engine_description" {
  description = "Description for the policy engine."
  type        = string
  default     = "AgentCore Policy Engine managed by Terraform"
}

variable "cedar_policies" {
  description = "List of Cedar policy definitions for the policy engine."
  type = list(object({
    name            = string
    description     = optional(string, "")
    cedar_statement = string
    validation_mode = optional(string, "FAIL_ON_ANY_FINDINGS")
  }))
  default = []
}

# -----------------------------------------------------------------------------
# Logging
# -----------------------------------------------------------------------------

variable "log_retention_days" {
  description = "Number of days to retain CloudWatch logs."
  type        = number
  default     = 90

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "log_retention_days must be a valid CloudWatch Logs retention value."
  }
}

# -----------------------------------------------------------------------------
# Log Delivery & Tracing (Observability)
# -----------------------------------------------------------------------------

variable "enable_runtime_log_delivery" {
  description = "Enable CloudWatch vended log delivery for the agent runtime (APPLICATION_LOGS)."
  type        = bool
  default     = false
}

variable "enable_runtime_tracing" {
  description = "Enable trace delivery to CloudWatch/X-Ray for the agent runtime."
  type        = bool
  default     = false
}

variable "runtime_log_delivery_log_group_name" {
  description = "Override the CloudWatch log group name for runtime vended log delivery. Defaults to /aws/vendedlogs/bedrock-agentcore/runtime/<runtime-id>."
  type        = string
  default     = null
}

variable "enable_identity_log_delivery" {
  description = "Enable CloudWatch vended log delivery for the workload identity resource associated with the runtime."
  type        = bool
  default     = false
}

variable "enable_identity_tracing" {
  description = "Enable trace delivery to CloudWatch/X-Ray for the workload identity resource."
  type        = bool
  default     = false
}

variable "identity_log_delivery_log_group_name" {
  description = "Override the CloudWatch log group name for identity vended log delivery. Defaults to /aws/vendedlogs/bedrock-agentcore/identity/<identity-id>."
  type        = string
  default     = null
}
