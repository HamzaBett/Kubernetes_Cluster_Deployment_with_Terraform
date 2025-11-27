#!/bin/bash

# Script to validate cluster connectivity and application health

set -e

echo "Starting validation process..."

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo "Error: kubectl is not installed. Please install kubectl before running this script."
    exit 1
fi

# Validate cluster connection
echo "Validating cluster connection..."
kubectl cluster-info

# Check node status
echo ""
echo "Checking node status..."
kubectl get nodes

# Check pod status
echo ""
echo "Checking pod status..."
kubectl get pods -A

# Check services
echo ""
echo "Checking services..."
kubectl get services

# Check ingress
echo ""
echo "Checking ingress..."
kubectl get ingress

# Test application connectivity
echo ""
echo "Testing application connectivity..."

# Get nginx service endpoint
NGINX_SERVICE=$(kubectl get svc -o jsonpath='{.items[?(@.metadata.name=="nginx-service")].status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
if [ -n "$NGINX_SERVICE" ]; then
    echo "Nginx service endpoint: http://$NGINX_SERVICE"
    echo "Testing nginx connectivity..."
    if curl -s --max-time 10 http://$NGINX_SERVICE > /dev/null; then
        echo "✓ Nginx service is accessible"
    else
        echo "✗ Nginx service is not accessible"
    fi
else
    echo "Nginx service load balancer not yet provisioned"
fi

# Get backend service cluster IP
BACKEND_SERVICE=$(kubectl get svc backend-api-service -o jsonpath='{.spec.clusterIP}')
if [ -n "$BACKEND_SERVICE" ]; then
    echo "Backend service ClusterIP: $BACKEND_SERVICE"
    # Test connectivity from within the cluster using a temporary pod
    echo "Testing backend connectivity from within cluster..."
    kubectl run connectivity-test --image=busybox --rm -it --restart=Never -- \
        wget -qO- http://backend-api-service:80/health 2>/dev/null && \
        echo "✓ Backend service is reachable within cluster" || \
        echo "✗ Backend service is not reachable within cluster"
else
    echo "Backend service not found"
fi

echo ""
echo "Validation completed."

exit 0
