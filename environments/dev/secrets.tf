# SSM Parameter Store - SecureString parameters for secrets
# These are created by Terraform but values are managed externally after initial creation.

resource "aws_ssm_parameter" "database_uri" {
  name  = "/${var.app_name}/${var.environment}/database-uri"
  type  = "SecureString"
  value = var.database_uri

  tags = { Name = "${var.app_name}-database-uri-${var.environment}" }

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "jwt_secret" {
  name  = "/${var.app_name}/${var.environment}/jwt-secret"
  type  = "SecureString"
  value = var.jwt_secret

  tags = { Name = "${var.app_name}-jwt-secret-${var.environment}" }

  lifecycle {
    ignore_changes = [value]
  }
}

# --- Apple private keys ---
# A parameter is created when its key ID is set, with a placeholder. The owner then
# stores the real key with the AWS CLI, and the next apply copies it to the Lambda.
# The backend treats the placeholder as a malformed key: the feature stays off.
locals {
  apple_private_keys = {
    for name, key in {
      "apns-private-key"         = { id = var.apns_key_id, env = "APNS_PRIVATE_KEY" }
      "apns-sandbox-private-key" = { id = var.apns_sandbox_key_id, env = "APNS_SANDBOX_PRIVATE_KEY" }
      "apple-signin-private-key" = { id = var.apple_signin_key_id, env = "APPLE_SIGNIN_PRIVATE_KEY" }
    } : name => key if key.id != ""
  }
}

resource "aws_ssm_parameter" "apple_private_key" {
  for_each = local.apple_private_keys

  name  = "/${var.app_name}/${var.environment}/${each.key}"
  type  = "SecureString"
  value = "PLACEHOLDER"

  tags = { Name = "${var.app_name}-${each.key}-${var.environment}" }

  lifecycle {
    ignore_changes = [value]
    # Apple lets each key be downloaded once. To switch a feature off, clear its
    # provider variable or, for Sign in with Apple, remove this guard on purpose.
    prevent_destroy = true
  }
}

data "aws_ssm_parameter" "apple_private_key" {
  for_each = local.apple_private_keys

  name       = "/${var.app_name}/${var.environment}/${each.key}"
  depends_on = [aws_ssm_parameter.apple_private_key]
}
