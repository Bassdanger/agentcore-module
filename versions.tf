terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.18.0"
    }
    awscc = {
      source  = "hashicorp/awscc"
      version = ">= 1.73.0"
    }
    time = {
      source  = "hashicorp/time"
      version = ">= 0.9"
    }
  }
}

resource "time_sleep" "gateway_iam_propagation" {
  count = var.create_gateway ? 1 : 0

  create_duration = "15s"

  depends_on = [
    aws_iam_role_policy.gateway_kms,
    aws_iam_role_policy.gateway_lambda,
  ]
}
