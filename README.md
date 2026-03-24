# Amazon Bedrock AgentCore Terraform Module

A comprehensive, security-hardened Terraform module for deploying Amazon Bedrock AgentCore resources with fully private VPC networking. This module provisions all AgentCore features — runtime, gateway, memory, tools, identity, and policy engine — through a single, flat-file module with no sub-modules.

## Features

- **Agent Runtime** — Containerized agent execution environment running in VPC mode
- **Runtime Endpoint** — Network-accessible interface for invoking the agent
- **MCP Gateway** — Convert APIs and Lambda functions into MCP-compatible tools
- **Gateway Targets** — Lambda or API endpoint integrations for the gateway
- **Memory** — Persistent storage across agent conversations with configurable strategies
- **Browser Tool** — Managed browser for web interaction
- **Code Interpreter** — Managed code execution environment
- **Policy Engine** — Cedar-based authorization policies for agent-to-tool access control
- **Identity** — Workload identity, OAuth2, and API key credential management
- **Token Vault** — CMK-encrypted credential storage

## Security & Compliance

This module is designed for Wiz compliance and AWS security best practices:

| Control | Implementation |
|---|---|
| Encryption at rest | KMS CMK for all resources (runtime, memory, gateway, logs, ECR, token vault) |
| Encryption in transit | TLS via VPC endpoints; no public internet traffic |
| Network isolation | Private subnets only; no IGW, no NAT; VPC endpoints for all AWS services |
| Least-privilege IAM | Separate roles per resource type with minimal permissions and source account conditions |
| Security groups | Egress restricted to VPC endpoints on port 443 only |
| Logging & monitoring | CloudWatch log groups with KMS encryption and configurable retention |
| VPC flow logs | Enabled by default for network traffic visibility |
| Default SG lockdown | Default security group has all rules removed |
| Image scanning | ECR scan-on-push enabled |
| Tag governance | All resources tagged with ManagedBy, Module, and Environment |
| Key rotation | KMS automatic key rotation enabled |

## Architecture

```
┌──────────────────────────────────────────────────────────────┐
│  Private VPC (no IGW, no NAT)                                │
│                                                              │
│  ┌─────────────────────┐   ┌──────────────────────────────┐  │
│  │  Private Subnets     │   │  VPC Endpoints               │  │
│  │                      │   │                              │  │
│  │  AgentCore Runtime ──┼───┤  bedrock-agentcore           │  │
│  │  Runtime Endpoint    │   │  bedrock-agentcore.gateway   │  │
│  │                      │   │  ecr.api / ecr.dkr           │  │
│  └──────────────────────┘   │  s3 (gateway)                │  │
│                              │  logs / monitoring           │  │
│                              │  kms / sts                   │  │
│                              │  bedrock / bedrock-runtime   │  │
│                              │  lambda                      │  │
│                              └──────────────────────────────┘  │
└──────────────────────────────────────────────────────────────┘
         │
         ▼
┌──────────────────────────────────────┐
│  AgentCore Services                  │
│                                      │
│  Gateway (MCP) ─── Policy Engine     │
│       │              (Cedar)         │
│       ▼                              │
│  Gateway Targets (Lambda)            │
│                                      │
│  Memory ─── Strategies               │
│  Browser Tool                        │
│  Code Interpreter                    │
│  Identity ─── Credential Providers   │
└──────────────────────────────────────┘
```

## Prerequisites

- **Terraform** >= 1.6 ([tfenv](https://github.com/tfutils/tfenv) recommended)
- **AWS CLI** configured with credentials
- **AWS Provider** >= 6.18.0
- **AWSCC Provider** >= 1.73.0 (only required when using policy engine or workload identity)
- Access to Amazon Bedrock AgentCore (GA since October 2025)

## Quick Start

```hcl
module "agentcore" {
  source = "path/to/agentcore_module"

  name_prefix = "my-agent"
  environment = "dev"

  # Runtime is created by default
  runtime_container_uri = "123456789012.dkr.ecr.us-east-1.amazonaws.com/my-agent:latest"

  tags = {
    Project = "my-project"
    Owner   = "platform-team"
  }
}
```

Then run:

```bash
terraform init
terraform plan
terraform apply
```

## Inputs

### General

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `name_prefix` | Prefix applied to all resource names | `string` | — | yes |
| `environment` | Deployment environment (dev, staging, prod) | `string` | `"dev"` | no |
| `tags` | Additional tags for all resources | `map(string)` | `{}` | no |

### Feature Toggles

| Name | Description | Type | Default |
|---|---|---|---|
| `create_vpc` | Create a new VPC with private subnets and endpoints | `bool` | `true` |
| `create_kms_key` | Create a new KMS CMK for encryption | `bool` | `true` |
| `create_ecr` | Create an ECR repository | `bool` | `true` |
| `create_runtime` | Create an AgentCore agent runtime | `bool` | `true` |
| `create_runtime_endpoint` | Create a runtime endpoint | `bool` | `true` |
| `create_gateway` | Create an MCP gateway | `bool` | `false` |
| `create_memory` | Create a memory resource | `bool` | `false` |
| `create_browser` | Create a browser tool | `bool` | `false` |
| `create_code_interpreter` | Create a code interpreter | `bool` | `false` |
| `create_policy_engine` | Create a policy engine (awscc provider) | `bool` | `false` |
| `create_identity` | Create identity and credential resources | `bool` | `false` |

### VPC Configuration

| Name | Description | Type | Default |
|---|---|---|---|
| `vpc_cidr` | CIDR block for the VPC | `string` | `"10.0.0.0/16"` |
| `vpc_az_count` | Number of availability zones (2-4) | `number` | `2` |
| `vpc_private_subnet_newbits` | Subnet CIDR newbits for cidrsubnet | `number` | `8` |
| `existing_vpc_id` | Existing VPC ID (when `create_vpc = false`) | `string` | `null` |
| `existing_vpc_cidr_block` | Existing VPC CIDR (when `create_vpc = false`) | `string` | `null` |
| `existing_private_subnet_ids` | Existing subnet IDs (when `create_vpc = false`) | `list(string)` | `[]` |
| `existing_runtime_security_group_id` | Existing runtime SG (when `create_vpc = false`) | `string` | `null` |
| `existing_endpoint_security_group_id` | Existing endpoint SG (when `create_vpc = false`) | `string` | `null` |

### KMS

| Name | Description | Type | Default |
|---|---|---|---|
| `existing_kms_key_arn` | Existing KMS key ARN (when `create_kms_key = false`) | `string` | `null` |
| `kms_key_deletion_window` | Days before KMS key deletion (7-30) | `number` | `30` |

### ECR

| Name | Description | Type | Default |
|---|---|---|---|
| `ecr_repository_name` | Override ECR repository name | `string` | `null` |
| `ecr_image_tag_mutability` | Tag mutability (MUTABLE or IMMUTABLE) | `string` | `"IMMUTABLE"` |
| `ecr_max_image_count` | Max images in lifecycle policy | `number` | `30` |

### Agent Runtime

| Name | Description | Type | Default |
|---|---|---|---|
| `runtime_name` | Override runtime name | `string` | `null` |
| `runtime_container_uri` | ECR container image URI | `string` | `null` |
| `runtime_container_tag` | Container tag (when using module ECR) | `string` | `"latest"` |
| `runtime_environment_variables` | Environment variables map | `map(string)` | `{}` |
| `runtime_protocol` | Server protocol (MCP, HTTP) | `string` | `null` |
| `runtime_authorizer_type` | Authorizer type (CUSTOM_JWT or null) | `string` | `null` |
| `runtime_authorizer_configuration` | JWT authorizer config | `object` | `null` |

### Runtime Endpoint

| Name | Description | Type | Default |
|---|---|---|---|
| `runtime_endpoint_name` | Override endpoint name | `string` | `null` |

### Gateway

| Name | Description | Type | Default |
|---|---|---|---|
| `gateway_name` | Override gateway name | `string` | `null` |
| `gateway_description` | Gateway description | `string` | `"AgentCore MCP Gateway managed by Terraform"` |
| `gateway_protocol_type` | Protocol type | `string` | `"MCP"` |
| `gateway_authorizer_type` | Auth type (CUSTOM_JWT or AWS_IAM) | `string` | `"AWS_IAM"` |
| `gateway_jwt_configuration` | JWT config for CUSTOM_JWT auth | `object` | `null` |
| `gateway_exception_level` | Exception level (INFO, WARN, ERROR) | `string` | `"ERROR"` |
| `gateway_targets` | List of gateway target configs | `list(object)` | `[]` |
| `gateway_interceptor_lambda_arns` | Interceptor Lambda ARNs (max 2) | `list(string)` | `[]` |
| `gateway_policy_engine_arn` | External policy engine ARN | `string` | `null` |
| `gateway_policy_engine_mode` | Policy enforcement mode (LOG_ONLY or ENFORCE) | `string` | `"ENFORCE"` |

### Memory

| Name | Description | Type | Default |
|---|---|---|---|
| `memory_name` | Override memory name | `string` | `null` |
| `memory_event_expiry_days` | Event expiry in days (7-365) | `number` | `90` |
| `memory_strategies` | Memory strategy configurations | `list(object)` | `[]` |

### Browser Tool

| Name | Description | Type | Default |
|---|---|---|---|
| `browser_name` | Override browser name | `string` | `null` |
| `browser_description` | Browser description | `string` | `"AgentCore Browser managed by Terraform"` |

### Code Interpreter

| Name | Description | Type | Default |
|---|---|---|---|
| `code_interpreter_name` | Override code interpreter name | `string` | `null` |
| `code_interpreter_description` | Code interpreter description | `string` | `"AgentCore Code Interpreter managed by Terraform"` |

### Identity & Credentials

| Name | Description | Type | Default |
|---|---|---|---|
| `workload_identity_name` | Workload identity name | `string` | `null` |
| `oauth2_credential_providers` | OAuth2 credential provider configs | `list(object)` | `[]` |
| `apikey_credential_providers` | API key credential provider configs | `list(object)` | `[]` |

### Policy Engine

| Name | Description | Type | Default |
|---|---|---|---|
| `policy_engine_name` | Override policy engine name | `string` | `null` |
| `policy_engine_description` | Policy engine description | `string` | `"AgentCore Policy Engine managed by Terraform"` |
| `cedar_policies` | Cedar policy definitions | `list(object)` | `[]` |

### Logging

| Name | Description | Type | Default |
|---|---|---|---|
| `log_retention_days` | CloudWatch log retention in days | `number` | `90` |

## Outputs

| Name | Description |
|---|---|
| `vpc_id` | ID of the VPC |
| `private_subnet_ids` | IDs of the private subnets |
| `runtime_security_group_id` | ID of the runtime security group |
| `endpoint_security_group_id` | ID of the endpoint security group |
| `kms_key_arn` | ARN of the KMS key |
| `kms_key_alias` | Alias of the KMS key |
| `ecr_repository_url` | URL of the ECR repository |
| `ecr_repository_arn` | ARN of the ECR repository |
| `agent_runtime_id` | ID of the agent runtime |
| `agent_runtime_arn` | ARN of the agent runtime |
| `agent_runtime_role_arn` | ARN of the runtime IAM role |
| `runtime_endpoint_id` | ID of the runtime endpoint |
| `runtime_endpoint_url` | URL of the runtime endpoint |
| `gateway_id` | ID of the gateway |
| `gateway_arn` | ARN of the gateway |
| `gateway_role_arn` | ARN of the gateway IAM role |
| `gateway_target_ids` | IDs of the gateway targets |
| `memory_id` | ID of the memory resource |
| `memory_arn` | ARN of the memory resource |
| `browser_id` | ID of the browser tool |
| `code_interpreter_id` | ID of the code interpreter |
| `workload_identity_arn` | ARN of the workload identity |
| `oauth2_credential_provider_names` | Names of OAuth2 credential providers |
| `apikey_credential_provider_names` | Names of API key credential providers |
| `policy_engine_id` | ID of the policy engine |
| `policy_engine_arn` | ARN of the policy engine |
| `cedar_policy_names` | Names of the Cedar policies |

## Examples

### Basic Runtime

Minimal deployment with an agent runtime and private VPC:

```bash
cd examples/basic-runtime
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
terraform init && terraform apply
```

See [examples/basic-runtime/](examples/basic-runtime/) for details.

### Gateway with Policy Engine

Demonstrates the AgentCore Policy Engine using Cedar policies to control agent-to-tool access:

```bash
cd examples/gateway-with-policy
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform apply
```

See [examples/gateway-with-policy/](examples/gateway-with-policy/) for details.

### Multi-Agent

Orchestrator + specialist agent pattern with Agent-to-Agent communication:

```bash
cd examples/multi-agent
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform apply
```

See [examples/multi-agent/](examples/multi-agent/) for details.

### Full-Featured Agent

All features enabled: runtime, gateway, memory, browser, code interpreter, and identity:

```bash
cd examples/full-featured-agent
cp terraform.tfvars.example terraform.tfvars
terraform init && terraform apply
```

See [examples/full-featured-agent/](examples/full-featured-agent/) for details.

## VPC Endpoints

When `create_vpc = true`, the module provisions the following endpoints for fully private connectivity (no internet access required):

| Endpoint | Type | Purpose |
|---|---|---|
| `bedrock-agentcore` | Interface | AgentCore data plane operations |
| `bedrock-agentcore.gateway` | Interface | Gateway invocations |
| `ecr.api` | Interface | ECR API calls |
| `ecr.dkr` | Interface | ECR Docker registry |
| `s3` | Gateway | ECR image layer storage |
| `logs` | Interface | CloudWatch Logs |
| `kms` | Interface | KMS encryption operations |
| `sts` | Interface | IAM role assumption |
| `monitoring` | Interface | CloudWatch Metrics |
| `bedrock-runtime` | Interface | Bedrock model invocation |
| `bedrock` | Interface | Bedrock control plane |
| `lambda` | Interface | Lambda function invocation |

## Cleanup

```bash
terraform destroy
```

If `terraform destroy` fails due to non-empty S3 buckets or ECR repositories:

```bash
aws ecr batch-delete-image --repository-name <repo-name> --image-ids imageTag=latest
terraform destroy
```

## Troubleshooting

### Provider Version Issues

```bash
terraform init -upgrade
```

### VPC Endpoint Connectivity

If the runtime cannot pull images or reach AWS services, verify that:
1. DNS hostnames and DNS support are enabled on the VPC
2. The endpoint security group allows ingress from the runtime security group on port 443
3. Private DNS is enabled on all interface endpoints

### Policy Engine

The policy engine uses the `awscc` provider. If you see errors related to the `awscc` provider, ensure it is configured:

```hcl
provider "awscc" {
  region = "us-east-1"
}
```

## License

Apache-2.0
