#!/bin/bash

# Script to automate deployment of the Kubernetes cluster and applications

set -e

echo "Starting deployment process..."

# Check if required tools are installed
for cmd in terraform aws kubectl helm; do
  if ! command -v $cmd &> /dev/null; then
    echo "Error: $cmd is not installed. Please install $cmd before running this script."
    exit 1
  fi
done

# Validate environment argument
if [ $# -eq 0 ]; then
    echo "Usage: $0 <environment>"
    echo "Environments: dev, staging, prod"
    exit 1
fi

ENVIRONMENT=$1

case $ENVIRONMENT in
    "dev"|"staging"|"prod")
        echo "Deploying to $ENVIRONMENT environment..."
        ;;
    *)
        echo "Invalid environment. Use: dev, staging, or prod"
        exit 1
        ;;
esac

# Set working directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TF_DIR="$PROJECT_ROOT/terraform/environments/$ENVIRONMENT"

# Validate Terraform directory exists
if [ ! -d "$TF_DIR" ]; then
    echo "Error: Terraform configuration for $ENVIRONMENT environment not found at $TF_DIR"
    exit 1
fi

# Initialize Terraform
echo "Initializing Terraform..."
cd "$TF_DIR"
terraform init

# Plan infrastructure changes
echo "Planning infrastructure changes..."
terraform plan -var-file="terraform.tfvars"

# Prompt for confirmation before applying
echo ""
read -p "Do you want to apply these changes? (yes/no): " confirm
if [[ $confirm != "yes" ]]; then
    echo "Deployment cancelled."
    exit 0
fi

# Apply Terraform configuration
echo "Applying Terraform configuration..."
terraform apply -auto-approve -var-file="terraform.tfvars"

# Get cluster name from Terraform output
CLUSTER_NAME=$(terraform output -raw cluster_name)
REGION=$(terraform output -raw region)

if [ -z "$CLUSTER_NAME" ]; then
    echo "Error: Could not get cluster name from Terraform output"
    exit 1
fi

# Configure kubectl
echo "Configuring kubectl for cluster: $CLUSTER_NAME"
aws eks --region $REGION update-kubeconfig --name $CLUSTER_NAME

# Verify cluster connection
echo "Verifying cluster connection..."
kubectl cluster-info

# Wait for nodes to be ready
echo "Waiting for worker nodes to be ready..."
kubectl wait --for=condition=ready node --all --timeout=300s

# Deploy applications using Helm
HELM_CHART_DIR="$PROJECT_ROOT/helm-charts/multi-service-app"
VALUES_FILE="$HELM_CHART_DIR/values-$ENVIRONMENT.yaml"

# Create environment-specific values file if it doesn't exist
if [ ! -f "$VALUES_FILE" ]; then
    echo "Creating environment-specific values file: $VALUES_FILE"
    cp "$HELM_CHART_DIR/values.yaml" "$VALUES_FILE"
    
    # Customize values based on environment
    case $ENVIRONMENT in
        "dev")
            sed -i 's/replicaCount: 2/replicaCount: 1/' "$VALUES_FILE"
            sed -i 's/nginx.replicaCount: 3/nginx.replicaCount: 1/' "$VALUES_FILE"
            sed -i 's/backend.replicaCount: 2/backend.replicaCount: 1/' "$VALUES_FILE"
            ;;
        "staging")
            sed -i 's/replicaCount: 2/replicaCount: 3/' "$VALUES_FILE"
            sed -i 's/nginx.replicaCount: 3/nginx.replicaCount: 3/' "$VALUES_FILE"
            sed -i 's/backend.replicaCount: 2/backend.replicaCount: 3/' "$VALUES_FILE"
            ;;
        "prod")
            sed -i 's/replicaCount: 2/replicaCount: 5/' "$VALUES_FILE"
            sed -i 's/nginx.replicaCount: 3/nginx.replicaCount: 5/' "$VALUES_FILE"
            sed -i 's/backend.replicaCount: 2/backend.replicaCount: 5/' "$VALUES_FILE"
            ;;
    esac
fi

# Install or upgrade Helm release
RELEASE_NAME="${CLUSTER_NAME}-app"
echo "Deploying application using Helm..."
helm upgrade --install $RELEASE_NAME $HELM_CHART_DIR -f $VALUES_FILE --namespace default --create-namespace

# Display deployed resources
echo "Deployment completed successfully!"
echo ""
echo "Cluster Information:"
echo "  Cluster Name: $CLUSTER_NAME"
echo "  Region: $REGION"
echo ""
echo "Application Status:"
helm status $RELEASE_NAME

# Show services
echo ""
echo "Services:"
kubectl get services

# Show ingress
echo ""
echo "Ingress:"
kubectl get ingress

echo ""
echo "Access your applications via the LoadBalancer endpoints above."

exit 0
