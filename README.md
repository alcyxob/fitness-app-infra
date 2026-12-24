# Fitness App Infrastructure

This repository contains Terraform configurations for deploying the Fitness App infrastructure on AWS using Lambda, API Gateway, ECR, and S3.

## 🏗️ Architecture Overview

### Components:
- **AWS Lambda**: Containerized Go API (arm64, 256MB, 30s timeout)
- **API Gateway HTTP API**: Routes all HTTP requests to Lambda
- **Amazon ECR**: Docker container registry (IMMUTABLE tags)
- **Amazon S3**: Video upload storage with lifecycle management
- **IAM Roles**: Lambda execution role with least-privilege access
- **CloudWatch**: Lambda logging

### Security Features:
- ✅ **Instance Profile Authentication**: App Runner uses IAM roles (no hardcoded credentials)
- ✅ **Least Privilege Access**: Minimal required permissions for S3 and ECR
- ✅ **Private S3 Bucket**: All access via pre-signed URLs
- ✅ **Encrypted Storage**: S3 server-side encryption enabled
- ✅ **Network Security**: Private container networking

## 📁 Project Structure

```
fitness-app-infra/
├── environments/
│   └── dev/
│       ├── main.tf           # Main infrastructure resources
│       ├── iam.tf            # IAM roles and policies
│       ├── variables.tf      # Input variables
│       ├── outputs.tf        # Output values
│       └── terraform.tfvars.example
├── versions.tf               # Terraform and provider versions
└── README.md
```

## 🚀 Quick Start

### Prerequisites:
- [Terraform](https://www.terraform.io/downloads.html) >= 1.3
- [AWS CLI](https://aws.amazon.com/cli/) configured with appropriate permissions
- Docker image pushed to ECR (or use `latest` tag initially)

### 1. Clone and Configure

```bash
cd fitness-app-infra/environments/dev
cp terraform.tfvars.example terraform.tfvars
```

### 2. Set Required Variables

Edit `terraform.tfvars`:
```hcl
# Required sensitive variables
database_uri = "mongodb+srv://username:password@cluster.mongodb.net/fitness_app_dev"
jwt_secret   = "your-super-secure-jwt-secret-minimum-32-characters-long"

# Optional customizations
aws_region   = "eu-west-1"
environment  = "dev"
```

### 3. Deploy Infrastructure

The live environment is managed with the state in S3 (rebuilt on 2026-12-24, see [state-rebuild/README.md](state-rebuild/README.md)).

### 4. Get Deployment Info

```bash
terraform output deployment_info
```

## 🔧 Configuration Options

### App Runner Scaling
```hcl
min_instances    = 1      # Minimum instances
max_instances    = 5      # Maximum instances  
max_concurrency  = 100    # Requests per instance
```

### Resource Sizing
```hcl
app_runner_cpu    = "1 vCPU"  # 0.25, 0.5, 1, 2, 4 vCPU
app_runner_memory = "2 GB"    # 0.5-12 GB
```

### S3 Lifecycle Management
- **Standard → IA**: 30 days
- **IA → Glacier**: 90 days (not playable in the app; see `video_archive_storage_class`)
- **Version Cleanup**: 30 days

## 🔐 IAM Roles Created

### Lambda execution role (`fitness-app-lambda-role-dev`)
- **Always**: CloudWatch Logs write, video bucket read/write/delete, SSM parameters under `/fitness-app/dev/` read
- **With `ses_domain`**: `ses:SendEmail` from `no-reply@<domain>` only
- **With `enable_video_kms_access`**: use of the video bucket's KMS key, through S3 only

## 📮 Account features (off by default)

See `terraform.tfvars.example` for all variables. Order:
1. Deploy the backend that supports the features.
2. Set `ses_domain`, `ses_route53_zone_id`, `apple_team_id` and the key IDs. This creates the SES identity, DNS records and SSM parameters with placeholders.
3. Store each Apple key with the AWS CLI: `aws ssm put-parameter --overwrite --name /fitness-app/dev/apns-private-key --value file://<key>.p8`
4. Once SES shows the domain as verified, set `mail_provider`, `push_provider` and `enable_account_deletion_task`, then apply again. This also copies the stored keys to the Lambda.

After changing a key in SSM, apply again. The state then contains the keys in readable form: keep it encrypted and private.

## 📊 Monitoring & Logging

### CloudWatch Integration:
- **Log Group**: `/aws/apprunner/fitness-app-service-dev`
- **Retention**: 14 days (configurable)
- **Structured Logging**: JSON format with correlation IDs

### Health Checks:
- **Endpoint**: `/health`
- **Interval**: 10 seconds
- **Timeout**: 5 seconds

## 🌐 Custom Domain Setup

1. **Set domain variable**:
   ```hcl
   custom_domain_name = "yourdomain.com"
   ```

2. **Apply Terraform**:
   ```bash
   terraform apply
   ```

3. **Add DNS records**:
   ```bash
   terraform output custom_domain_validation_records
   ```

4. **Create CNAME records** in your DNS provider using the output values.

## 🔄 CI/CD

- **Pull requests**: format and validation. A plan runs only once remote state exists.
- **Push to `main`**: changes nothing in AWS.
- **Apply**: started by hand (workflow "Terraform CD"). It stops without remote state, and if anything would be deleted or replaced, or a Lambda variable removed. Logs show actions and addresses, never values.

**The Terraform state is in S3 since 2026-12-24.** Apply from a laptop until the workflow roles exist, see step 6 in [state-rebuild/README.md](state-rebuild/README.md).

## 🛠️ Troubleshooting

### Common Issues:

#### 1. S3 Access Denied
```bash
# Check IAM role attachment
aws iam list-attached-role-policies --role-name fitness-app-apprunner-instance-role-dev
```

#### 2. App Runner Service Failed
```bash
# Check logs
aws logs describe-log-groups --log-group-name-prefix "/aws/apprunner/fitness-app"
```

#### 3. ECR Pull Errors
```bash
# Verify ECR permissions
aws ecr describe-repositories --repository-names fitness-app-backend-dev
```

### Debug Commands:
```bash
# View current deployment
terraform show

# Check outputs
terraform output

# Validate configuration
terraform validate
```

## 🔒 Security Best Practices

### ✅ Implemented:
- No hardcoded credentials
- Instance profile authentication
- Encrypted S3 storage
- Private bucket with pre-signed URLs
- Least privilege IAM policies
- VPC isolation (App Runner managed)

### 🔄 Recommended Additions:
- AWS Secrets Manager for sensitive config
- CloudTrail for audit logging
- AWS Config for compliance monitoring
- VPC endpoints for private communication

## 📈 Cost Optimization

### Current Setup:
- **App Runner**: Pay per use (CPU/Memory/Requests)
- **S3**: Lifecycle policies reduce storage costs
- **ECR**: Image lifecycle policies limit storage
- **CloudWatch**: 14-day log retention

### Cost Monitoring:
```bash
# View estimated costs
aws ce get-cost-and-usage --time-period Start=2024-01-01,End=2024-01-31 --granularity MONTHLY --metrics BlendedCost
```

## 🆘 Support

### Useful Commands:
```bash
# Check App Runner service status
aws apprunner describe-service --service-arn $(terraform output -raw app_runner_service_arn)

# View recent logs
aws logs tail /aws/apprunner/fitness-app-service-dev --follow

# Test health endpoint
curl $(terraform output -raw app_runner_service_url)/health
```

### Resources:
- [AWS App Runner Documentation](https://docs.aws.amazon.com/apprunner/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS IAM Best Practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
