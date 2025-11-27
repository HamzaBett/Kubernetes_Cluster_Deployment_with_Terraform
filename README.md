# Kubernetes Cluster Deployment with Terraform

## Overview
This project provides a production-ready infrastructure as code (IaC) solution for deploying a Kubernetes cluster on AWS EKS using Terraform, along with Kubernetes manifests and Helm charts for application deployment.

## Project Structure
```
/terraform                # Terraform modules and configurations
  /modules                # Reusable Terraform modules
    /vpc                  # VPC module
    /eks                  # EKS cluster module
    /worker-nodes         # Worker nodes module
  /environments           # Environment-specific configurations
    /dev
    /staging
    /prod
/kubernetes               # Kubernetes manifests
/helm-charts              # Custom Helm charts
/scripts                  # Automation scripts
```

## Prerequisites
- Terraform >= 1.0
- AWS CLI configured with appropriate permissions
- kubectl
- Helm 3
- AWS account with sufficient privileges for EKS, VPC, EC2, IAM, and S3 resources

## Setup Instructions

### 1. Configure AWS Credentials
Ensure your AWS credentials are configured:
```bash
aws configure
```

### 2. Initialize Terraform Backend
Create an S3 bucket for Terraform state storage and DynamoDB table for state locking:
```bash
aws s3api create-bucket --bucket <your-unique-bucket-name> --region <your-region> --create-bucket-configuration LocationConstraint=<your-region>
aws dynamodb create-table --table-name terraform-locking --attribute-definitions AttributeName=LockID,AttributeType=S --key-schema AttributeName=LockID,KeyType=HASH --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 --region <your-region>
```

### 3. Deploy Infrastructure
Navigate to your desired environment and apply the configuration:

```bash
cd terraform/environments/dev
terraform init
terraform plan
terraform apply
```

### 4. Configure kubectl
After cluster creation, configure kubectl to connect to your EKS cluster:
```bash
aws eks --region $(terraform output -raw region) update-kubeconfig --name $(terraform output -raw cluster_name)
```

### 5. Deploy Applications
Apply Kubernetes manifests or deploy Helm charts:
```bash
# Using manifests
kubectl apply -f ../kubernetes/

# Using Helm
helm install myapp ../helm-charts/myapp -f ../helm-charts/myapp/values-dev.yaml
```

## Directory Structure Details

### Terraform Configuration
The project uses a modular approach with reusable components:

- **VPC Module**: Creates a VPC with public and private subnets across multiple availability zones
- **EKS Module**: Provisions an EKS cluster with managed node groups
- **Worker Nodes Module**: Configures auto-scaling groups with appropriate instance types

### Environments
Environment-specific configurations allow for different settings in development, staging, and production:
- Different instance types and counts
- Varied security group rules
- Separate S3 backend configurations

## Security Considerations
- All worker nodes are in private subnets
- Public access to the EKS API endpoint is restricted to corporate IP ranges
- IAM roles are scoped to least privilege
- Secrets are managed through Kubernetes Secrets (consider integrating with AWS Secrets Manager in production)

## Scaling and High Availability
- The cluster is deployed across multiple availability zones
- Managed node groups provide automatic scaling
- NAT gateways are deployed in each public subnet for outbound internet access

## Monitoring and Maintenance
Consider integrating with AWS CloudWatch for monitoring and logging. Regularly update worker node AMIs to ensure security patches are applied.

## Cleanup
To destroy all resources and avoid ongoing charges:
```bash
terraform destroy
