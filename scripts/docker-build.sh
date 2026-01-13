#!/bin/bash

# ==============================================
# DOCKER BUILD SCRIPT
# ==============================================

set -e  # Exit on any error
set -u  # Exit on undefined variable

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
IMAGE_NAME="muchtodo-backend"
IMAGE_TAG="1.0"
DOCKERFILE="Dockerfile"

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

# Check if Docker is installed
check_docker() {
    print_header "Checking Docker Installation"
    
    if ! command -v docker &> /dev/null; then
        print_message "$RED" "Error: Docker is not installed!"
        print_message "$YELLOW" "Please install Docker from: https://docs.docker.com/get-docker/"
        exit 1
    fi
    
    print_message "$GREEN" "✓ Docker is installed: $(docker --version)"
    
    # Check if Docker daemon is running
    if ! docker info &> /dev/null; then
        print_message "$RED" "Error: Docker daemon is not running!"
        print_message "$YELLOW" "Please start Docker and try again."
        exit 1
    fi
    
    print_message "$GREEN" "✓ Docker daemon is running"
}

# Check if Dockerfile exists
check_dockerfile() {
    print_header "Checking Dockerfile"
    
    if [ ! -f "$DOCKERFILE" ]; then
        print_message "$RED" "Error: $DOCKERFILE not found!"
        print_message "$YELLOW" "Please ensure you're running this script from the project root."
        exit 1
    fi
    
    print_message "$GREEN" "✓ $DOCKERFILE found"
}

# Build Docker image
build_image() {
    print_header "Building Docker Image"
    
    print_message "$YELLOW" "Building image: $IMAGE_NAME:$IMAGE_TAG"
    print_message "$YELLOW" "This may take a few minutes..."
    echo ""
    
    # Build with progress output
    docker build \
        -t "$IMAGE_NAME:$IMAGE_TAG" \
        -t "$IMAGE_NAME:latest" \
        -f "$DOCKERFILE" \
        . || {
        print_message "$RED" "Error: Docker build failed!"
        exit 1
    }
    
    echo ""
    print_message "$GREEN" "✓ Image built successfully!"
}

# Display image information
show_image_info() {
    print_header "Image Information"
    
    # Get image size
    IMAGE_SIZE=$(docker images "$IMAGE_NAME:$IMAGE_TAG" --format "{{.Size}}")
    
    print_message "$GREEN" "Image Name: $IMAGE_NAME"
    print_message "$GREEN" "Image Tag: $IMAGE_TAG"
    print_message "$GREEN" "Image Size: $IMAGE_SIZE"
    
    echo ""
    print_message "$YELLOW" "Available images:"
    docker images "$IMAGE_NAME"
}

# Optionally load image into Kind cluster
load_to_kind() {
    print_header "Load Image to Kind Cluster (Optional)"
    
    if command -v kind &> /dev/null; then
        read -p "Do you want to load this image into Kind cluster? (y/n): " -n 1 -r
        echo ""
        
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            # Check if Kind cluster exists
            if kind get clusters &> /dev/null | grep -q "kind"; then
                print_message "$YELLOW" "Loading image into Kind cluster..."
                kind load docker-image "$IMAGE_NAME:$IMAGE_TAG" || {
                    print_message "$RED" "Warning: Failed to load image into Kind"
                    print_message "$YELLOW" "You may need to create a Kind cluster first"
                }
                print_message "$GREEN" "✓ Image loaded into Kind cluster"
            else
                print_message "$YELLOW" "No Kind cluster found. Skipping..."
            fi
        fi
    else
        print_message "$YELLOW" "Kind is not installed. Skipping..."
    fi
}

# Main execution
main() {
    clear
    
    print_header "MuchTodo Docker Build Script"
    
    check_docker
    check_dockerfile
    build_image
    show_image_info
    load_to_kind
    
    echo ""
    print_header "Build Complete!"
    print_message "$GREEN" "✓ Image $IMAGE_NAME:$IMAGE_TAG is ready to use"
    echo ""
    print_message "$YELLOW" "Next steps:"
    print_message "$YELLOW" "1. Test with Docker Compose: ./scripts/docker-run.sh"
    print_message "$YELLOW" "2. Deploy to Kubernetes: ./scripts/k8s-deploy.sh"
    echo ""
}

# Run main function
main