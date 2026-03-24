# -----------------------------------------------------------------------------
# Workload Identity (via awscc provider)
# -----------------------------------------------------------------------------

resource "awscc_bedrockagentcore_workload_identity" "this" {
  count = var.create_identity ? 1 : 0

  name = coalesce(var.workload_identity_name, "${local.name_prefix_snake}_identity")

  tags = [for k, v in local.tags : { key = k, value = v }]
}

# -----------------------------------------------------------------------------
# OAuth2 Credential Providers
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_oauth2_credential_provider" "this" {
  count = var.create_identity ? length(var.oauth2_credential_providers) : 0

  name                       = var.oauth2_credential_providers[count.index].name
  credential_provider_vendor = var.oauth2_credential_providers[count.index].credential_provider_vendor

  oauth2_provider_config {
    custom_oauth2_provider_config {
      client_id     = var.oauth2_credential_providers[count.index].client_id
      client_secret = var.oauth2_credential_providers[count.index].client_secret

      dynamic "oauth_discovery" {
        for_each = var.oauth2_credential_providers[count.index].issuer_url != null ? [1] : []
        content {
          discovery_url = var.oauth2_credential_providers[count.index].issuer_url
        }
      }
    }
  }

  tags = local.tags
}

# -----------------------------------------------------------------------------
# API Key Credential Providers
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_api_key_credential_provider" "this" {
  count = var.create_identity ? length(var.apikey_credential_providers) : 0

  name    = var.apikey_credential_providers[count.index].name
  api_key = var.apikey_credential_providers[count.index].api_key

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Token Vault CMK – encrypts the default token vault
# -----------------------------------------------------------------------------

resource "aws_bedrockagentcore_token_vault_cmk" "this" {
  count = var.create_identity ? 1 : 0

  kms_configuration {
    key_type    = "CustomerManagedKey"
    kms_key_arn = local.kms_key_arn
  }
}
