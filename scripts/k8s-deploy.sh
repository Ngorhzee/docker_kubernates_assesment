#!/bin/bash

# This script deploys the MuchTodo application to a Kubernetes cluster
#
# Usage: ./scripts/k8s-deploy.sh

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="muchtodo"
IMAGE_NAME="muchtodo-backend"
IMAGE_TAG="1.0"
KUBECTL_BIN="kubectl"

# Print colored message
print_message() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# Print section header
print_header() {
    echo ""
    print_message "$YELLOW" "=========================================="
    print_message "$YELLOW" "$1"
    print_message "$YELLOW" "=========================================="
    echo ""
}

# Check prerequisites
check_prerequisites() {
    print_header "Checking Prerequisites"
    
    # Check kubectl
    if ! command -v $KUBECTL_BIN &> /dev/null; then
        print_message "$RED" "Error: kubectl is not installed!"
        print_message "$YELLOW" "Install from: https://kubernetes.io/docs/tasks/tools/"
        exit 1
    fi
    print_message "$GREEN" "✓ kubectl installed: $($KUBECTL_BIN version --client --short 2>/dev/null || $KUBECTL_BIN version --client)"
    
    # Check cluster connectivity
    if ! $KUBECTL_BIN cluster-info &> /dev/null; then
        print_message "$RED" "Error: Cannot connect to Kubernetes cluster!"
        print_message "$YELLOW" "Please ensure your cluster is running and kubeconfig is configured."
        exit 1
    fi
    print_message "$GREEN" "✓ Connected to Kubernetes cluster"
    
    # Check if using Kind
    if command -v kind &> /dev/null; then
        if kind get clusters 2>/dev/null | grep -q "kind"; then
            print_message "$GREEN" "✓ Using Kind cluster"
            KIND_CLUSTER=true
        fi
    fi
    
    # Check Docker image
    if docker images "$IMAGE_NAME:$IMAGE_TAG" --format "{{.Repository}}" | grep -q "$IMAGE_NAME"; then
        print_message "$GREEN" "✓ Docker image found: $IMAGE_NAME:$IMAGE_TAG"
    else
        print_message "$YELLOW" "Warning: Docker image $IMAGE_NAME:$IMAGE_TAG not found locally"
        print_message "$YELLOW" "Run './scripts/docker-build.sh' first"
        exit 1
    fi
}

# Load image to Kind
load_image_to_kind() {
    if [ "$KIND_CLUSTER" = true ]; then
        print_header "Loading Image to Kind Cluster"
        
        print_message "$YELLOW" "Loading image: $IMAGE_NAME:$IMAGE_TAG"
        kind load docker-image "$IMAGE_NAME:$IMAGE_TAG" || {
            print_message "$RED" "Error: Failed to load image to Kind"
            exit 1
        }
        print_message "$GREEN" "✓ Image loaded to Kind cluster"
    fi
}

# Create namespace
create_namespace() {
    print_header "Creating Namespace"
    
    if $KUBECTL_BIN get namespace $NAMESPACE &> /dev/null; then
        print_message "$YELLOW" "Namespace $NAMESPACE already exists"
    else
        $KUBECTL_BIN apply -f kubernetes/namespace.yaml
        print_message "$GREEN" "✓ Namespace created: $NAMESPACE"
    fi
}

# Deploy MongoDB
deploy_mongodb() {
    print_header "Deploying MongoDB"
    
    print_message "$YELLOW" "Applying MongoDB manifests..."
    
    # Apply in order
    $KUBECTL_BIN apply -f kubernetes/mongodb/mongodb-secret.yaml
    print_message "$GREEN" "✓ MongoDB Secret applied"
    
    $KUBECTL_BIN apply -f kubernetes/mongodb/mongodb-configmap.yaml
    print_message "$GREEN" "✓ MongoDB ConfigMap applied"
    
    $KUBECTL_BIN apply -f kubernetes/mongodb/mongodb-pvc.yaml
    print_message "$GREEN" "✓ MongoDB PVC applied"
    
    $KUBECTL_BIN apply -f kubernetes/mongodb/mongodb-deployment.yaml
    print_message "$GREEN" "✓ MongoDB Deployment applied"
    
    $KUBECTL_BIN apply -f kubernetes/mongodb/mongodb-service.yaml
    print_message "$GREEN" "✓ MongoDB Service applied"
    
    # Wait for MongoDB to be ready
    print_message "$YELLOW" "Waiting for MongoDB to be ready..."
    $KUBECTL_BIN wait --for=condition=available --timeout=120s \
        deployment/mongodb-deployment -n $NAMESPACE || {
        print_message "$RED" "Error: MongoDB deployment failed to become ready"
        print_message "$YELLOW" "Check with: kubectl logs -n $NAMESPACE -l app=mongodb"
        exit 1
    }
    
    print_message "$GREEN" "✓ MongoDB is ready"
}

# Deploy Backend
deploy_backend() {
    print_header "Deploying Backend API"
    
    print_message "$YELLOW" "Applying Backend manifests..."
    
    $KUBECTL_BIN apply -f kubernetes/backend/backend-secret.yaml
    print_message "$GREEN" "✓ Backend Secret applied"
    
    $KUBECTL_BIN apply -f kubernetes/backend/backend-configmap.yaml
    print_message "$GREEN" "✓ Backend ConfigMap applied"
    
    $KUBECTL_BIN apply -f kubernetes/backend/backend-deployment.yaml
    print_message "$GREEN" "✓ Backend Deployment applied"
    
    $KUBECTL_BIN apply -f kubernetes/backend/backend-service.yaml
    print_message "$GREEN" "✓ Backend Service applied"
    
    # Wait for backend to be ready
    print_message "$YELLOW" "Waiting for Backend to be ready..."
    $KUBECTL_BIN wait --for=condition=available --timeout=120s \
        deployment/backend-deployment -n $NAMESPACE || {
        print_message "$RED" "Error: Backend deployment failed to become ready"
        print_message "$YELLOW" "Check with: kubectl logs -n $NAMESPACE -l app=backend"
        exit 1
    }
    
    print_message "$GREEN" "✓ Backend is ready"
}

# Setup Ingress
setup_ingress() {
    print_header "Setting up Ingress"
    
    # Check if Ingress controller is installed
    if $KUBECTL_BIN get namespace ingress-nginx &> /dev/null; then
        print_message "$GREEN" "✓ Ingress controller already installed"
    else
        print_message "$YELLOW" "Installing Ingress controller for Kind..."
        $KUBECTL_BIN apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
        
        print_message "$YELLOW" "Waiting for Ingress controller to be ready..."
        $KUBECTL_BIN wait --namespace ingress-nginx \
            --for=condition=ready pod \
            --selector=app.kubernetes.io/component=controller \
            --timeout=90s
        
        print_message "$GREEN" "✓ Ingress controller installed"
    fi
    
    # Apply Ingress resource
    $KUBECTL_BIN apply -f kubernetes/ingress.yaml
    print_message "$GREEN" "✓ Ingress resource applied"
}

# Show deployment status
show_status() {
    print_header "Deployment Status"
    
    print_message "$BLUE" "Namespace:"
    $KUBECTL_BIN get namespace $NAMESPACE
    
    echo ""
    print_message "$BLUE" "Pods:"
    $KUBECTL_BIN get pods -n $NAMESPACE -o wide
    
    echo ""
    print_message "$BLUE" "Services:"
    $KUBECTL_BIN get services -n $NAMESPACE
    
    echo ""
    print_message "$BLUE" "Deployments:"
    $KUBECTL_BIN get deployments -n $NAMESPACE
    
    echo ""
    print_message "$BLUE" "Ingress:"
    $KUBECTL_BIN get ingress -n $NAMESPACE
}

# Show access URLs
show_urls() {
    print_header "Access URLs"
    
    # Get NodePort
    NODEPORT=$($KUBECTL_BIN get service backend-nodeport -n $NAMESPACE -o jsonpath='{.spec.ports[0].nodePort}')
    
    print_message "$GREEN" "🚀 Backend API (NodePort):"
    print_message "$GREEN" "   http://localhost:$NODEPORT"
    print_message "$GREEN" "   http://localhost:$NODEPORT/health"
    print_message "$GREEN" "   http://localhost:$NODEPORT/ping"
    
    echo ""
    print_message "$GREEN" "🌐 Backend API (Ingress):"
    print_message "$GREEN" "   http://muchtodo.local"
    print_message "$GREEN" "   http://muchtodo.local/health"
    
    echo ""
    print_message "$YELLOW" "Note: For Ingress to work, add to /etc/hosts:"
    print_message "$YELLOW" "   127.0.0.1 muchtodo.local"
}

# Test deployment
test_deployment() {
    print_header "Testing Deployment"
    
    # Get NodePort
    NODEPORT=$($KUBECTL_BIN get service backend-nodeport -n $NAMESPACE -o jsonpath='{.spec.ports[0].nodePort}')
    
    print_message "$YELLOW" "Waiting for API to be ready..."
    
    # Wait for API to be healthy
    max_attempts=30
    attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if curl -s -f http://localhost:$NODEPORT/health > /dev/null 2>&1; then
            echo ""
            print_message "$GREEN" "✓ API is healthy!"
            
            echo ""
            print_message "$YELLOW" "Testing endpoints..."
            echo ""
            
            print_message "$BLUE" "GET /ping:"
            curl -s http://localhost:$NODEPORT/ping | jq '.' || echo ""
            
            echo ""
            print_message "$BLUE" "GET /health:"
            curl -s http://localhost:$NODEPORT/health | jq '.' || echo ""
            
            return 0
        fi
        
        attempt=$((attempt + 1))
        echo -n "."
        sleep 2
    done
    
    echo ""
    print_message "$RED" "Error: API did not become healthy"
    print_message "$YELLOW" "Check logs with: kubectl logs -n $NAMESPACE -l app=backend"
    return 1
}

# Show next steps
show_next_steps() {
    print_header "Next Steps"
    
    print_message "$YELLOW" "Useful commands:"
    echo ""
    print_message "$BLUE" "View all resources:"
    echo "  kubectl get all -n $NAMESPACE"
    echo ""
    print_message "$BLUE" "View pod logs:"
    echo "  kubectl logs -n $NAMESPACE -l app=backend -f"
    echo "  kubectl logs -n $NAMESPACE -l app=mongodb -f"
    echo ""
    print_message "$BLUE" "Describe a pod:"
    echo "  kubectl describe pod <pod-name> -n $NAMESPACE"
    echo ""
    print_message "$BLUE" "Execute command in pod:"
    echo "  kubectl exec -it <pod-name> -n $NAMESPACE -- /bin/sh"
    echo ""
    print_message "$BLUE" "Port forward to pod:"
    echo "  kubectl port-forward -n $NAMESPACE service/backend-service 8080:8080"
    echo ""
    print_message "$BLUE" "Delete deployment:"
    echo "  ./scripts/k8s-cleanup.sh"
}

# Main execution
main() {
    clear
    
    print_header "MuchTodo Kubernetes Deployment"
    
    check_prerequisites
    load_image_to_kind
    create_namespace
    deploy_mongodb
    deploy_backend
    setup_ingress
    
    echo ""
    show_status
    echo ""
    show_urls
    echo ""
    
    # Test deployment
    if test_deployment; then
        print_message "$GREEN" "✓ Deployment successful!"
    else
        print_message "$YELLOW" "Deployment completed but health check failed"
    fi
    
    show_next_steps
    
    echo ""
    print_header "Deployment Complete!"
}

# Run main function
main