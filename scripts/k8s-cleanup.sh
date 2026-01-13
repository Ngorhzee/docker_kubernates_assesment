#!/bin/bash

# ==============================================
# KUBERNETES CLEANUP SCRIPT


set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="muchtodo"
DELETE_PVC=false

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

# Parse arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --all)
                DELETE_PVC=true
                shift
                ;;
            *)
                print_message "$RED" "Unknown option: $1"
                echo "Usage: $0 [--all]"
                exit 1
                ;;
        esac
    done
}

# Check prerequisites
check_prerequisites() {
    print_header "Checking Prerequisites"
    
    if ! command -v kubectl &> /dev/null; then
        print_message "$RED" "Error: kubectl is not installed!"
        exit 1
    fi
    print_message "$GREEN" "✓ kubectl found"
    
    if ! kubectl cluster-info &> /dev/null; then
        print_message "$RED" "Error: Cannot connect to Kubernetes cluster!"
        exit 1
    fi
    print_message "$GREEN" "✓ Connected to cluster"
}

# Show current resources
show_current_resources() {
    print_header "Current Resources in $NAMESPACE"
    
    if ! kubectl get namespace $NAMESPACE &> /dev/null; then
        print_message "$YELLOW" "Namespace $NAMESPACE does not exist"
        return
    fi
    
    echo ""
    print_message "$BLUE" "Pods:"
    kubectl get pods -n $NAMESPACE 2>/dev/null || echo "None"
    
    echo ""
    print_message "$BLUE" "Services:"
    kubectl get services -n $NAMESPACE 2>/dev/null || echo "None"
    
    echo ""
    print_message "$BLUE" "Deployments:"
    kubectl get deployments -n $NAMESPACE 2>/dev/null || echo "None"
    
    echo ""
    print_message "$BLUE" "Ingress:"
    kubectl get ingress -n $NAMESPACE 2>/dev/null || echo "None"
    
    echo ""
    print_message "$BLUE" "PersistentVolumeClaims:"
    kubectl get pvc -n $NAMESPACE 2>/dev/null || echo "None"
}

# Confirm deletion
confirm_deletion() {
    print_header "Confirm Deletion"
    
    print_message "$RED" "⚠️  WARNING: This will delete all resources in namespace '$NAMESPACE'"
    
    if [ "$DELETE_PVC" = true ]; then
        print_message "$RED" "⚠️  INCLUDING PERSISTENTVOLUMECLAIMS (ALL DATA WILL BE LOST!)"
    else
        print_message "$YELLOW" "PersistentVolumeClaims will be preserved (data safe)"
        print_message "$YELLOW" "Use --all flag to also delete PVCs"
    fi
    
    echo ""
    read -p "Are you sure you want to continue? (yes/no): " -r
    echo ""
    
    if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        print_message "$YELLOW" "Cleanup cancelled"
        exit 0
    fi
}

# Delete Ingress
delete_ingress() {
    print_header "Deleting Ingress"
    
    if kubectl get ingress -n $NAMESPACE &> /dev/null; then
        kubectl delete -f kubernetes/ingress.yaml 2>/dev/null || true
        print_message "$GREEN" "✓ Ingress deleted"
    else
        print_message "$YELLOW" "No Ingress resources found"
    fi
}

# Delete Backend
delete_backend() {
    print_header "Deleting Backend"
    
    kubectl delete -f kubernetes/backend/backend-service.yaml 2>/dev/null || true
    print_message "$GREEN" "✓ Backend Service deleted"
    
    kubectl delete -f kubernetes/backend/backend-deployment.yaml 2>/dev/null || true
    print_message "$GREEN" "✓ Backend Deployment deleted"
    
    kubectl delete -f kubernetes/backend/backend-configmap.yaml 2>/dev/null || true
    print_message "$GREEN" "✓ Backend ConfigMap deleted"
    
    kubectl delete -f kubernetes/backend/backend-secret.yaml 2>/dev/null || true
    print_message "$GREEN" "✓ Backend Secret deleted"
}

# Delete MongoDB
delete_mongodb() {
    print_header "Deleting MongoDB"
    
    kubectl delete -f kubernetes/mongodb/mongodb-service.yaml 2>/dev/null || true
    print_message "$GREEN" "✓ MongoDB Service deleted"
    
    kubectl delete -f kubernetes/mongodb/mongodb-deployment.yaml 2>/dev/null || true
    print_message "$GREEN" "✓ MongoDB Deployment deleted"
    
    if [ "$DELETE_PVC" = true ]; then
        kubectl delete -f kubernetes/mongodb/mongodb-pvc.yaml 2>/dev/null || true
        print_message "$GREEN" "✓ MongoDB PVC deleted (DATA DELETED!)"
    else
        print_message "$YELLOW" "MongoDB PVC preserved (data safe)"
    fi
    
    kubectl delete -f kubernetes/mongodb/mongodb-configmap.yaml 2>/dev/null || true
    print_message "$GREEN" "✓ MongoDB ConfigMap deleted"
    
    kubectl delete -f kubernetes/mongodb/mongodb-secret.yaml 2>/dev/null || true
    print_message "$GREEN" "✓ MongoDB Secret deleted"
}

# Delete namespace
delete_namespace() {
    print_header "Deleting Namespace"
    
    read -p "Do you want to delete the namespace '$NAMESPACE'? (yes/no): " -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        kubectl delete namespace $NAMESPACE 2>/dev/null || true
        print_message "$GREEN" "✓ Namespace deleted"
        
        # Wait for namespace to be fully deleted
        print_message "$YELLOW" "Waiting for namespace to be fully deleted..."
        kubectl wait --for=delete namespace/$NAMESPACE --timeout=60s 2>/dev/null || true
    else
        print_message "$YELLOW" "Namespace preserved"
    fi
}

# Verify cleanup
verify_cleanup() {
    print_header "Verifying Cleanup"
    
    if ! kubectl get namespace $NAMESPACE &> /dev/null; then
        print_message "$GREEN" "✓ Namespace deleted successfully"
        return
    fi
    
    REMAINING=$(kubectl get all -n $NAMESPACE 2>/dev/null | wc -l)
    
    if [ "$REMAINING" -eq 0 ]; then
        print_message "$GREEN" "✓ All resources deleted successfully"
    else
        print_message "$YELLOW" "Some resources may still be terminating"
        echo ""
        print_message "$BLUE" "Remaining resources:"
        kubectl get all -n $NAMESPACE 2>/dev/null || true
        
        if [ "$DELETE_PVC" = false ]; then
            echo ""
            print_message "$BLUE" "Preserved PVCs:"
            kubectl get pvc -n $NAMESPACE 2>/dev/null || true
        fi
    fi
}

# Show cleanup summary
show_summary() {
    print_header "Cleanup Summary"
    
    print_message "$GREEN" "✓ Cleanup completed"
    
    if [ "$DELETE_PVC" = false ]; then
        echo ""
        print_message "$YELLOW" "Note: PersistentVolumeClaims were preserved"
        print_message "$YELLOW" "Your MongoDB data is still available"
        print_message "$YELLOW" "Next deployment will reuse the existing data"
        echo ""
        print_message "$YELLOW" "To delete PVCs and all data:"
        echo "  ./scripts/k8s-cleanup.sh --all"
    else
        echo ""
        print_message "$RED" "⚠️  All data including PVCs was deleted"
        print_message "$YELLOW" "Next deployment will start with fresh data"
    fi
    
    echo ""
    print_message "$BLUE" "To redeploy:"
    echo "  ./scripts/k8s-deploy.sh"
}

# Main execution
main() {
    parse_args "$@"
    
    clear
    
    print_header "MuchTodo Kubernetes Cleanup"
    
    check_prerequisites
    show_current_resources
    confirm_deletion
    
    delete_ingress
    delete_backend
    delete_mongodb
    delete_namespace
    
    verify_cleanup
    show_summary
    
    echo ""
    print_header "Cleanup Complete!"
}

# Run main function
main "$@"