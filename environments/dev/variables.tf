variable "aws_region" {
  description = "The AWS region to deploy resources in."
  type        = string
  default     = "eu-west-1"
}

variable "app_name" {
  description = "A name prefix for resources."
  type        = string
  default     = "fitness-app"
}

variable "environment" {
  description = "The deployment environment (e.g., dev, staging, prod)."
  type        = string
  default     = "dev"
}

variable "ecr_image_tag" {
  description = "The Docker image tag to deploy (e.g., 'latest' or a specific version)."
  type        = string
  default     = "latest"
}

variable "s3_bucket_name_suffix" {
  description = "A suffix to make the S3 bucket name unique."
  type        = string
  default     = "videos"
}

# --- Lambda Configuration ---
variable "lambda_memory_size" {
  description = "Memory size for the Lambda function in MB."
  type        = number
  default     = 256
}

variable "lambda_timeout" {
  description = "Timeout for the Lambda function in seconds."
  type        = number
  default     = 30
}

# --- Application Environment Variables ---
variable "database_name" {
  description = "Name of the database."
  type        = string
  default     = "fitness_app_dev"
}

variable "jwt_expiration" {
  description = "JWT expiration duration string (e.g., '1h', '60m')."
  type        = string
  default     = "60m"
}


variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 14
}

# --- S3 Configuration ---
variable "s3_region" {
  description = "The AWS region for the S3 bucket (should match aws_region usually)."
  type        = string
  default     = "eu-west-1"
}

variable "s3_use_ssl" {
  description = "Whether the S3 endpoint uses SSL."
  type        = string
  default     = "true"
}

variable "cors_allowed_origins" {
  description = "List of allowed origins for CORS configuration."
  type        = list(string)
  default     = ["https://dev-api.fitnessapp.jutechnik.com"]

  validation {
    condition     = var.environment == "dev" || !contains(var.cors_allowed_origins, "*")
    error_message = "Wildcard '*' origin is not allowed in non-dev environments."
  }
}

# --- Custom Domain (Optional) ---

variable "apple_app_bundle_id" {
  description = "The Apple App Bundle ID."
  type        = string
  default     = "com.jutechnik.FitnessClient"
}

variable "google_web_client_id" {
  description = "Google OAuth Web Client ID for verifying Google Sign-In ID tokens."
  type        = string
  default     = "572151937259-59h48jtckvgrsvfh1lmgq2ataao3uqai.apps.googleusercontent.com"
}

variable "alert_email" {
  description = "Email address for CloudWatch alarm notifications."
  type        = string
  default     = ""
}

variable "monthly_budget_limit" {
  description = "Monthly AWS budget limit in USD."
  type        = string
  default     = "50"
}

variable "enable_s3_replication" {
  description = "Enable S3 cross-region replication. Overkill for dev; enable for production."
  type        = bool
  default     = false
}

variable "s3_replica_region" {
  description = "Destination region for S3 cross-region replication."
  type        = string
  default     = "eu-central-1"
}

# --- Secrets (initial seed values, managed externally after creation) ---
variable "database_uri" {
  description = "MongoDB connection URI. Stored in SSM as SecureString."
  type        = string
  sensitive   = true
}

variable "jwt_secret" {
  description = "JWT signing secret. Stored in SSM as SecureString."
  type        = string
  sensitive   = true
}

# --- Account features (all off by default) ---
variable "ses_domain" {
  description = "Domain that sends email through SES, e.g. fitnessapp.jutechnik.com. Empty: no SES resources."
  type        = string
  default     = ""
}

variable "ses_route53_zone_id" {
  description = "Route 53 zone for the DKIM, SPF and DMARC records. Empty: add the records by hand (output ses_dkim_tokens)."
  type        = string
  default     = ""
}

variable "mail_provider" {
  description = "MAIL_PROVIDER of the backend: empty (no email) or 'ses'. Needs ses_domain."
  type        = string
  default     = ""

  validation {
    condition     = contains(["", "ses"], var.mail_provider)
    error_message = "mail_provider must be empty or 'ses'."
  }
}

variable "push_provider" {
  description = "PUSH_PROVIDER of the backend: empty (no push) or 'apns'. Needs apple_team_id and apns_key_id."
  type        = string
  default     = ""

  validation {
    condition     = contains(["", "apns"], var.push_provider)
    error_message = "push_provider must be empty or 'apns'."
  }
}

variable "apple_team_id" {
  description = "Apple Developer team ID. Needed for push and for revoking Sign in with Apple."
  type        = string
  default     = ""
}

variable "apns_key_id" {
  description = "ID of the APNs key for Production. Creates the SSM parameter apns-private-key."
  type        = string
  default     = ""
}

variable "apns_sandbox_key_id" {
  description = "ID of the APNs key for Sandbox (development builds only). Creates the SSM parameter apns-sandbox-private-key."
  type        = string
  default     = ""
}

variable "apple_signin_key_id" {
  description = "ID of the Sign in with Apple key, used to revoke access. Creates the SSM parameter apple-signin-private-key."
  type        = string
  default     = ""
}

variable "trainer_deletion_client_plans" {
  description = "What happens to clients' plans when their trainer deletes the account: empty (backend default, keep), 'keep' or 'delete'."
  type        = string
  default     = ""

  validation {
    condition     = contains(["", "keep", "delete"], var.trainer_deletion_client_plans)
    error_message = "trainer_deletion_client_plans must be empty, 'keep' or 'delete'."
  }
}

variable "enable_account_deletion_task" {
  description = "Start the API Lambda hourly to finish account deletions. Enable after the backend supports it."
  type        = bool
  default     = false
}

# --- Video bucket fixes (defaults keep today's behaviour) ---
variable "enable_video_kms_access" {
  description = "Let the Lambda role use the video bucket's KMS key. Without it, uploads and downloads through signed links are refused."
  type        = bool
  default     = false
}

variable "video_archive_storage_class" {
  description = "Storage class after 90 days: 'GLACIER' (files cannot be played until restored), 'GLACIER_IR' (playable at once) or empty (stay in STANDARD_IA)."
  type        = string
  default     = "GLACIER"

  validation {
    condition     = contains(["", "GLACIER", "GLACIER_IR"], var.video_archive_storage_class)
    error_message = "video_archive_storage_class must be empty, 'GLACIER' or 'GLACIER_IR'."
  }
}
