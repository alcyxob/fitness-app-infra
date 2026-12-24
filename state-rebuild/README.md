# Rebuilding the Terraform state

**Done on 2026-12-24: steps 1 to 4.** 33 imported, 2 added, 0 destroyed; the next plan showed no changes. Steps 5 and 6 are open. The rest is kept as a record and for another rebuild. In step 3 the check stops at first, because the Lambda settings are only known after the SSM tags change: apply the two `aws_ssm_parameter` resources with `-target`, then plan and check again.

The `dev` environment is live, but its Terraform state is lost. This puts the existing resources into a new state in S3. **OWNER** marks steps that need the owner's yes. Nothing in this folder is active until it is copied.

Use Terraform 1.17.3, as in the workflows (at least 1.11), and:

```bash
aws sso login --profile jutechnik
export AWS_PROFILE=jutechnik AWS_REGION=eu-west-1
export TF_VAR_database_uri="" TF_VAR_jwt_secret=""   # stored values are kept
```

## 0. Look for the old state first
- HCP Terraform (app.terraform.io): organization `fitnessapp`, workspace `fitnessapp-infra`, tab States. AWS role `tfc-role` trusts it and was last used on 2025-08-13. The Lambda setup is from 2026-05-18, so that state is probably older.
- Any laptop used in May 2026: `environments/dev/terraform.tfstate`.

If you find a state that contains `aws_lambda_function.api`, stop: use it instead of step 3 and review the plan again. Never use the App Runner state from 2025 with this code.

## 1. OWNER: create the state bucket
```bash
cd backend-bootstrap
terraform init && terraform plan    # 5 to add, 0 to change, 0 to destroy
terraform apply
```
The bucket is private, versioned, encrypted and HTTPS-only. The state in it holds the database address and the JWT secret in readable form: limit who can read it. This small configuration has its own local state. Do not run it again without that file.

## 2. Switch on the backend and add the imports
On a branch from `main`:
```bash
cd environments/dev
cp ../../state-rebuild/backend.tf ../../state-rebuild/imports.tf .
terraform init                      # must say: configured the backend "s3"
terraform state list                # must be empty
```

## 3. Plan (reads only)
```bash
terraform plan -out=tfplan
../../scripts/check-plan.sh tfplan
```
The second command must end with "Plan check passed". It also stops if a Lambda variable that was set by hand (for example `STRIPE_*`) would be removed: add that variable to Terraform first. `tfplan` contains secrets: do not share it, and delete it afterwards. Look at the plan on your own screen only: an import can print current values, including the Lambda settings.

**Correct result: 33 to import, 2 to add, 0 to destroy, 0 to replace.** The trial on 2026-12-23 showed these changes, all in place:

| Resource | Change |
|---|---|
| `lambda_throttles`, `api_5xx` alarms | created |
| `lambda_errors`, `lambda_duration` alarms | new thresholds from the code |
| API and video bucket CORS | `*` becomes `https://dev-api.fitnessapp.jutechnik.com`. The iPhone app is not affected. To keep `*`, set `cors_allowed_origins` |
| Log group, ECR repository, video bucket, SNS topic, both alarms | tags; `force_destroy = false` on the bucket |

With `alert_email` set, an email subscription and a budget alert are added too. The trial left out the two SSM parameters and the Lambda settings, so check those with care; the plain Lambda settings were compared separately. The SSM parameters may change tags, never their value. On the Lambda, no setting may disappear or change: `jwt_expiration` in `dev.auto.tfvars` keeps the live session length.

**Stop** if the plan replaces or deletes anything, creates a KMS key, bucket, role, API, Lambda or SSM parameter, or changes `image_uri` or the bucket's encryption key.

## 4. OWNER: apply
```bash
terraform apply tfplan && rm tfplan
terraform plan                      # must say: No changes
curl -fsS https://dev-api.fitnessapp.jutechnik.com/health
```
Then delete `environments/dev/imports.tf`, keep `backend.tf`, and commit.

## 5. OWNER: move the video key permission into Terraform
On 2026-12-23 the inline policy `fitness-app-video-kms-dev` was added to `fitness-app-lambda-role-dev` by hand. Terraform does not manage it and leaves it alone. Replace it in this order, so that access never lapses:
1. Set `enable_video_kms_access = true` in `dev.auto.tfvars`. The plan must show exactly 2 to add. Apply.
2. Check that the new policy is attached:
   `aws iam list-attached-role-policies --role-name fitness-app-lambda-role-dev` lists `fitness-app-video-kms-policy-dev`.
3. Only then: `aws iam delete-role-policy --role-name fitness-app-lambda-role-dev --policy-name fitness-app-video-kms-dev`
4. Upload and play a video in the app. If it fails, add the inline policy again.

## 6. OWNER: allow the workflows (optional)
`github-actions-role` trusts only the `fitness-app` repository and can only deploy images. Do not widen it. Create two roles for `fitness-app-infra`: one that can read (plan) and one that can change (apply, `main` branch only). Both need the state object and its `.tflock` file. Put their ARNs into the repository variables `TF_PLAN_ROLE_ARN` and `TF_APPLY_ROLE_ARN`. Until then, apply from a laptop. This repository is public, and so are its workflow logs.

## Not in Terraform
- In use, leave alone: the domain `dev-api.fitnessapp.jutechnik.com` with its certificate and DNS records, `github-actions-role`.
- Left over from App Runner and HCP Terraform: roles `fitness-app-apprunner-access-role-dev`, `fitness-app-apprunner-instance-role-dev` and `tfc-role` with their policies, log group `/aws/apprunner/fitness-app-service-dev`. Deleting them is a separate decision.
