# NOT ACTIVE. Terraform does not read this folder.
# Copy to environments/dev/ only when following README.md in this folder.
# IDs read from the live account on 2026-12-23. No secret values.

# --- Container images ---
import {
  to = aws_ecr_repository.app_ecr_repo
  id = "fitness-app-backend-dev"
}

import {
  to = aws_ecr_lifecycle_policy.app_ecr_lifecycle
  id = "fitness-app-backend-dev"
}

# --- Video bucket ---
import {
  to = aws_s3_bucket.video_uploads_bucket
  id = "fitness-app-dev-videos-938835673448-eu-west-1"
}

import {
  to = aws_s3_bucket_ownership_controls.video_uploads_bucket_ownership
  id = "fitness-app-dev-videos-938835673448-eu-west-1"
}

import {
  to = aws_s3_bucket_versioning.video_uploads_bucket_versioning
  id = "fitness-app-dev-videos-938835673448-eu-west-1"
}

import {
  to = aws_s3_bucket_server_side_encryption_configuration.video_uploads_bucket_encryption
  id = "fitness-app-dev-videos-938835673448-eu-west-1"
}

import {
  to = aws_s3_bucket_lifecycle_configuration.video_uploads_bucket_lifecycle
  id = "fitness-app-dev-videos-938835673448-eu-west-1"
}

import {
  to = aws_s3_bucket_public_access_block.video_uploads_bucket_public_access
  id = "fitness-app-dev-videos-938835673448-eu-west-1"
}

import {
  to = aws_s3_bucket_policy.video_uploads_ssl_only
  id = "fitness-app-dev-videos-938835673448-eu-west-1"
}

import {
  to = aws_s3_bucket_cors_configuration.video_uploads_bucket_cors
  id = "fitness-app-dev-videos-938835673448-eu-west-1"
}

# --- KMS keys. Without these two, Terraform would create new keys and switch to them. ---
import {
  to = aws_kms_key.s3_encryption
  id = "624ab717-5c1b-4fe6-b8ca-223361fb4e0b"
}

import {
  to = aws_kms_key.cloudwatch_logs
  id = "6b0ceeaf-315a-4b04-9c3a-8cd80a047413"
}

import {
  to = aws_kms_alias.cloudwatch_logs
  id = "alias/fitness-app-cloudwatch-logs-dev"
}

# --- Lambda role ---
import {
  to = aws_iam_role.lambda_execution_role
  id = "fitness-app-lambda-role-dev"
}

import {
  to = aws_iam_role_policy_attachment.lambda_basic_execution
  id = "fitness-app-lambda-role-dev/arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

import {
  to = aws_iam_policy.app_s3_access_policy
  id = "arn:aws:iam::938835673448:policy/fitness-app-s3-access-policy-dev"
}

import {
  to = aws_iam_role_policy_attachment.lambda_s3_attachment
  id = "fitness-app-lambda-role-dev/arn:aws:iam::938835673448:policy/fitness-app-s3-access-policy-dev"
}

import {
  to = aws_iam_policy.app_ssm_parameter_policy
  id = "arn:aws:iam::938835673448:policy/fitness-app-ssm-parameter-policy-dev"
}

import {
  to = aws_iam_role_policy_attachment.lambda_ssm_attachment
  id = "fitness-app-lambda-role-dev/arn:aws:iam::938835673448:policy/fitness-app-ssm-parameter-policy-dev"
}

# --- Secrets. The import reads the real values into the state. ---
import {
  to = aws_ssm_parameter.database_uri
  id = "/fitness-app/dev/database-uri"
}

import {
  to = aws_ssm_parameter.jwt_secret
  id = "/fitness-app/dev/jwt-secret"
}

# --- API ---
import {
  to = aws_cloudwatch_log_group.lambda_logs
  id = "/aws/lambda/fitness-app-api-dev"
}

import {
  to = aws_lambda_function.api
  id = "fitness-app-api-dev"
}

import {
  to = aws_lambda_permission.apigw
  id = "fitness-app-api-dev/AllowAPIGateway"
}

import {
  to = aws_apigatewayv2_api.api
  id = "n0vtstg88d"
}

import {
  to = aws_apigatewayv2_stage.default
  id = "n0vtstg88d/$default"
}

import {
  to = aws_apigatewayv2_integration.lambda
  id = "n0vtstg88d/p3ul8hv"
}

import {
  to = aws_apigatewayv2_route.default
  id = "n0vtstg88d/4xnur62"
}

# --- Monitoring, budget, WAF. The api_5xx and lambda_throttles alarms do not exist yet. ---
import {
  to = aws_sns_topic.app_alerts
  id = "arn:aws:sns:eu-west-1:938835673448:fitness-app-alerts-dev"
}

import {
  to = aws_cloudwatch_metric_alarm.lambda_errors
  id = "fitness-app-dev-lambda-errors"
}

import {
  to = aws_cloudwatch_metric_alarm.lambda_duration
  id = "fitness-app-dev-lambda-duration"
}

import {
  to = aws_budgets_budget.monthly
  id = "938835673448:fitness-app-monthly-budget-dev"
}

import {
  to = aws_wafv2_web_acl.app_waf
  id = "a724b0c6-94c5-4470-b510-9978d9d5afcc/fitness-app-waf-dev/REGIONAL"
}
