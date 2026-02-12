#!/bin/bash

# Deploy product-backend to GKE
# This script assumes you have:
# 1. gcloud CLI installed and authenticated
# 2. kubectl installed
# 3. GKE cluster already created (via Terraform)

set -e

# Configuration
PROJECT_ID="graphite-hook-479308-p6"
CLUSTER_NAME="production-cluster"
REGION="us-central1"
MANIFESTS_DIR="product-backend"

echo "=========================================="
echo "Deploying product-backend to GKE"
echo "=========================================="

# Step 1: Get GKE cluster credentials
echo ""
echo "[1/4] Getting GKE cluster credentials..."
gcloud container clusters get-credentials "$CLUSTER_NAME" \
    --region "$REGION" \
    --project "$PROJECT_ID"

# Verify connection
echo ""
echo "[2/4] Verifying cluster connection..."
kubectl cluster-info
kubectl get nodes

# Step 3: Apply Kubernetes manifests in order
echo ""
echo "[3/4] Deploying Kubernetes manifests..."

# Create namespace first
echo "  - Creating namespace..."
kubectl apply -f "$MANIFESTS_DIR/namespace.yaml"

# Apply secrets (must be before deployments that reference them)
echo "  - Creating secrets..."
kubectl apply -f "$MANIFESTS_DIR/dockerhub-secret.yaml"
kubectl apply -f "$MANIFESTS_DIR/backend-secrets.yaml"

# Apply configmap
echo "  - Creating configmap..."
kubectl apply -f "$MANIFESTS_DIR/backend-config.yaml"

# Deploy MongoDB (backend depends on it)
echo "  - Deploying MongoDB..."
kubectl apply -f "$MANIFESTS_DIR/mongodb.yaml"

# Wait for MongoDB to be ready
echo "  - Waiting for MongoDB to be ready..."
kubectl wait --for=condition=available --timeout=120s \
    deployment/mongodb-deployment -n product-backend

# Deploy backend application
echo "  - Deploying backend application..."
kubectl apply -f "$MANIFESTS_DIR/deployment.yaml"
kubectl apply -f "$MANIFESTS_DIR/service.yaml"

# Wait for backend to be ready
echo "  - Waiting for backend to be ready..."
kubectl wait --for=condition=available --timeout=120s \
    deployment/product-backend-deployment -n product-backend

# Step 4: Show deployment status
echo ""
echo "[4/4] Deployment complete! Checking status..."
echo ""
echo "Pods:"
kubectl get pods -n product-backend

echo ""
echo "Services:"
kubectl get services -n product-backend

echo ""
echo "=========================================="
echo "Waiting for LoadBalancer external IP..."
echo "=========================================="

# Wait for external IP (timeout after 3 minutes)
TIMEOUT=180
ELAPSED=0
while [ $ELAPSED -lt $TIMEOUT ]; do
    EXTERNAL_IP=$(kubectl get service product-backend-service -n product-backend \
        -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")

    if [ -n "$EXTERNAL_IP" ]; then
        echo ""
        echo "=========================================="
        echo "SUCCESS! Your backend is accessible at:"
        echo "http://$EXTERNAL_IP:3000"
        echo "=========================================="
        exit 0
    fi

    echo "  Waiting for external IP... ($ELAPSED seconds elapsed)"
    sleep 10
    ELAPSED=$((ELAPSED + 10))
done

echo ""
echo "External IP not yet assigned. Check later with:"
echo "kubectl get service product-backend-service -n product-backend"
