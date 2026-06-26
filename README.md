# Deployment Status Dashboard
### DevOps Assessment — Siddhan Intelligence

A Node.js application deployed on AWS EC2 using Terraform for infrastructure provisioning and GitHub Actions for automated CI/CD. Every push to `main` automatically deploys to the live server within 23 seconds.

**Live URL:** http://98.84.113.238  
**Health Check:** http://98.84.113.238/api/health  
**GitHub:** https://github.com/akash7-8/devops-assessment

---

## Architecture
  
![Architecture Diagram](architecture.png)

| Component | Technology |
|-----------|-----------|
| Cloud Provider | AWS (us-east-1) |
| Virtual Machine | EC2 t3.micro — Amazon Linux 2 |
| Infrastructure as Code | Terraform v1.x |
| CI/CD Pipeline | GitHub Actions |
| Runtime | Node.js v16 + Express |
| Process Manager | pm2 |
| IAM | EC2 Role with SSMManagedInstanceCore policy |
| Firewall | Security Group — ports 80 and 22 only |

---

## Application

The app is a **Deployment Status Dashboard** that serves two endpoints:

```
GET /            → HTML dashboard showing status, version, uptime, last deploy time
GET /api/health  → JSON health check: { status, version, uptime, timestamp }
```

The version displayed on the dashboard is read from `version.txt`, which the CI/CD pipeline automatically updates with the commit SHA on every deployment. This makes the pipeline's activity directly visible on the live page.

---

## Project Structure

```
devops-assessment/
├── app/
│   ├── index.js          # Express server — dashboard UI + /api/health endpoint
│   ├── package.json      # Node dependencies
│   └── version.txt       # Auto-updated by CI/CD pipeline on every deploy
├── terraform/
│   ├── main.tf           # EC2, Security Group, IAM Role, Instance Profile
│   ├── variables.tf      # Configurable inputs (region, instance type, key name)
│   └── outputs.tf        # Prints public IP and app URL after terraform apply
├── .github/
│   └── workflows/
│       └── deploy.yml    # GitHub Actions CI/CD pipeline
├── architecture.png      # Infrastructure architecture diagram
├── .gitignore            # Excludes .pem, .tfvars, .terraform/, tfstate
└── README.md
```

---

## Infrastructure Setup (Terraform)

### Prerequisites

- AWS CLI configured with IAM user credentials
- Terraform >= 1.0 installed
- EC2 Key Pair (`devops-key`) created in AWS Console

### Deploy Infrastructure

```bash
cd terraform
terraform init
terraform fmt
terraform validate
terraform apply
```

Terraform will output:

```
Outputs:
  app_url     = "http://98.84.113.238"
  instance_id = "i-02f8091b2ada24fc8"
  public_dns  = "ec2-98-84-113-238.compute-1.amazonaws.com"
  public_ip   = "98.84.113.238"
```

### Resources Created

| Resource | Name | Purpose |
|----------|------|---------|
| `aws_iam_role` | devops-assessment-ec2-role | Grants EC2 AWS service permissions |
| `aws_iam_instance_profile` | devops-assessment-ec2-profile | Attaches role to EC2 |
| `aws_security_group` | devops-assessment-sg | Firewall: allows port 80 + 22 only |
| `aws_instance` | devops-assessment-server | t3.micro EC2 running the app |

### Tear Down

```bash
terraform destroy
```

---

## CI/CD Pipeline (GitHub Actions)

**File:** `.github/workflows/deploy.yml`  
**Trigger:** Every push to the `main` branch  
**Average runtime:** ~23 seconds

### Pipeline Steps

```
1. Checkout latest code from GitHub
2. Extract short commit SHA for version tagging
3. SSH into EC2 (using encrypted GitHub Secrets)
4. On EC2:
   ├── Load nvm environment
   ├── git pull origin main
   ├── Write new version string → version.txt
   ├── npm install (production dependencies)
   └── pm2 restart dashboard
5. Verify deployment via GET /api/health
```

### GitHub Secrets Required

| Secret | Description |
|--------|-------------|
| `EC2_HOST` | Public IP of the EC2 instance |
| `EC2_USER` | SSH username (`ec2-user`) |
| `EC2_SSH_KEY` | Contents of the private key (.pem file) |

Credentials are stored as encrypted GitHub Secrets and never appear in code.

---

## Manual Server Setup (First Deploy)

After `terraform apply`, SSH into the instance and set up the runtime:

```bash
ssh -i "devops-key.pem" ec2-user@98.84.113.238

# Install Node.js via nvm
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh | bash
source ~/.bashrc
nvm install 16 && nvm use 16

# Install pm2
npm install -g pm2

# Deploy app
mkdir -p ~/app && cd ~/app
git init
git remote add origin https://github.com/akash7-8/devops-assessment.git
git fetch origin main && git checkout -f main
npm install

# Allow Node to bind to port 80
sudo setcap 'cap_net_bind_service=+ep' $(which node)

# Start and persist
pm2 start index.js --name "dashboard"
pm2 save
```

All subsequent deployments are handled automatically by the GitHub Actions pipeline.

---

## Design Decisions

**Single VM over containers:** The assessment asks for VM deployment. A single EC2 with pm2 is straightforward, observable, and sufficient for this workload — no orchestration overhead.

**IAM Role over access keys:** The EC2 instance is assigned an IAM Role (`AmazonSSMManagedInstanceCore`) rather than hardcoding AWS credentials in any file. This follows the principle of least privilege and is the correct production pattern.

**Node.js + Express:** Minimal footprint, zero build step, runs directly on the EC2. Appropriate for a dashboard with two routes.

**pm2 as process manager:** Keeps the app running after SSH sessions end, auto-restarts on crash, and survives instance reboots via `pm2 save` + `pm2 startup`.

**appleboy/ssh-action for deployment:** Lightweight, widely used GitHub Action for SSH-based deployments. No additional AWS services needed for this scope.

**Version string from CI run number + commit SHA:** `v1.0.{run_number}-{sha}` gives a unique, traceable version on every deploy that connects the live app directly to a GitHub commit.

---

## Trade-Offs Considered

| Decision | This Assessment | Production Alternative |
|----------|----------------|------------------------|
| **HTTPS** | HTTP only — no SSL | ACM certificate + Application Load Balancer |
| **Instance type** | t3.micro (free tier) | t3.small+ with Auto Scaling Group |
| **Availability** | Single AZ — one EC2 | Multi-AZ with ALB and health checks |
| **Terraform state** | Local `terraform.tfstate` | S3 backend + DynamoDB state locking |
| **Deployment method** | Direct SSH from GitHub Actions | AWS CodeDeploy or pull-based pipeline |
| **Database** | None — stateless app | RDS for persistent data |
| **Monitoring** | pm2 status + /api/health | CloudWatch metrics + alarms |

---

## Cost Awareness

| Resource | Monthly Cost |
|----------|-------------|
| EC2 t3.micro (750 hrs free tier) | **$0.00** |
| Security Group | **$0.00** |
| IAM Role | **$0.00** |
| GitHub Actions (public repo) | **$0.00** |
| **Total (within free tier)** | **$0.00/month** |
| Estimated after 12-month free tier | ~$8.50/month |

The stack was intentionally kept minimal — no NAT Gateway, no Elastic IP, no RDS, no ALB — to remain entirely within AWS free tier limits throughout development and assessment.

---

## Verification

**Live dashboard:**
```
http://98.84.113.238
```

**Health endpoint:**
```bash
curl http://98.84.113.238/api/health
# {"status":"ok","version":"v1.0.2-7925078","uptime":"0h 2m 22s","timestamp":"2026-06-26T10:12:34.251Z"}
```

**Pipeline status:**
```
https://github.com/akash7-8/devops-assessment/actions
```

---

## Tech Stack Summary

```
Infrastructure  → Terraform (AWS provider v5.x)
Cloud           → AWS EC2 t3.micro, IAM, Security Group
OS              → Amazon Linux 2
Runtime         → Node.js v16.20.2 + Express v4.18
Process manager → pm2 v7.0.1
CI/CD           → GitHub Actions (ubuntu-latest runner)
Deployment      → appleboy/ssh-action v1.0.0
Version control → Git + GitHub
```
