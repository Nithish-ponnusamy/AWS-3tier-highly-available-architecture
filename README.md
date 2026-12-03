# Highly Available 3-Tier Web Architecture on AWS (Terraform + GitHub Actions)

A web application on AWS that stays online if a server or an Availability Zone fails, scales with load, and keeps the app servers and database off the public internet. Everything is created with Terraform and deployed through a GitHub Actions pipeline.

![Architecture](docs/architecture.png)

## Architecture

| Tier | Service | Network |
|---|---|---|
| Presentation | Application Load Balancer (HTTPS, HTTP redirect) | Public subnets, 2 AZs |
| Application | EC2 in an Auto Scaling group (2 to 4 servers) | Private app subnets, 2 AZs |
| Data | RDS MySQL | Private database subnets, 2 AZs |

Supporting services: NAT Gateway, Security Groups (internet -> ALB -> app -> database), IAM role, Secrets Manager (database password), Systems Manager Session Manager (no SSH), ACM and Route 53 (HTTPS), CloudWatch alarms with SNS email alerts.

## Repository layout

```
.
├── versions.tf  variables.tf  main.tf  outputs.tf  terraform.tfvars
├── modules/
│   ├── network/      VPC, subnets, IGW, NAT, route tables, security groups
│   ├── database/     RDS MySQL, subnet group, password in Secrets Manager
│   ├── compute/      IAM, launch template, ALB, HTTPS, Auto Scaling
│   └── monitoring/   SNS topic and CloudWatch alarms
├── .github/workflows/terraform.yml
└── docs/             diagram and screenshots
```

## Security decisions
- Database and app servers are in private subnets. The database route table has no internet route.
- Each security group accepts traffic only from the layer in front of it.
- The database password is created and stored by AWS Secrets Manager. It is never in code or in Terraform variables.
- Servers authenticate with an IAM role that can read only one secret. No access keys.
- No SSH port. Access is through Session Manager.
- IMDSv2 is required on all instances. The database is encrypted at rest.
- GitHub Actions signs in to AWS with OIDC, so no AWS keys are stored in GitHub.

## Run it yourself

### 1. Requirements
Terraform 1.10 or newer, AWS CLI, an AWS account with a budget alert, and (optional) a Route 53 hosted zone for HTTPS.

### 2. Remote state (one time)
```bash
BUCKET=tfstate-<your-name>-<random-number>
aws s3api create-bucket --bucket $BUCKET --region ap-south-1 \
  --create-bucket-configuration LocationConstraint=ap-south-1
aws s3api put-bucket-versioning --bucket $BUCKET --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket $BUCKET --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
```
Put the bucket name in `versions.tf`.

### 3. Deploy
```bash
export TF_VAR_alert_email="you@example.com"
terraform init
terraform plan
terraform apply
```
Confirm the SNS subscription email, then open the `app_url` output.

No domain? Set `domain_name` and `hosted_zone_name` to `""` in `terraform.tfvars` and the app runs over HTTP on the load balancer address.

### 4. Pipeline
| Event | What runs |
|---|---|
| Pull request | format check, init, validate, plan |
| Push to main | format check, init, validate, plan |
| Manual run (Actions tab) | plan, apply or destroy, your choice |

Apply and destroy are manual on purpose, so merging code never creates paid resources by accident.

Repository secrets required: `AWS_ROLE_ARN` (role the pipeline assumes through OIDC) and `ALERT_EMAIL`.

### 5. Clean up
```bash
terraform destroy
```
Check Billing the next day. NAT Gateway, ALB and RDS bill per hour.

## What I tested
- Load balancing across two AZs (instance ID and zone change on refresh)
- Self-healing: terminated an instance and the Auto Scaling group replaced it
- Scale-out under a CPU stress test (`stress-ng`)
- Alarm emails by stopping the app on one server
- Database not reachable from the internet

## Challenges and fixes
- `AccessDenied` reading the secret: the instance role was missing a scoped policy.
- Timeout connecting to RDS: the database security group needed port 3306 from the app security group.

## Future improvements
Multi-AZ RDS with a failover test, one NAT Gateway per AZ, WAF on the ALB, a security scan (Trivy or Checkov) in the pipeline, and a CloudFront layer.
