#!/bin/bash

# ==============================================
# DOCKER COMPOSE RUN SCRIPT
# ==============================================
# This script runs the application using Docker Compose
#
# Usage: ./scripts/docker-run.sh [start|stop|restart|logs|status]

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
COMPOSE_FILE="docker-compose.yml"
ENV_FILE=".env"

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
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        print_message "$RED" "Error: Docker is not installed!"
        exit 1
    fi
    print_message "$GREEN" "✓ Docker installed"
    
    # Check Docker Compose
    if ! docker compose version &> /dev/null; then
        print_message "$RED" "Error: Docker Compose is not installed!"
        exit 1
    fi
    print_message "$GREEN" "✓ Docker Compose installed"
    
    # Check compose file
    if [ ! -f "$COMPOSE_FILE" ]; then
        print_message "$RED" "Error: $COMPOSE_FILE not found!"
        exit 1
    fi
    print_message "$GREEN" "✓ $COMPOSE_FILE found"
    
    # Check .env file
    if [ ! -f "$ENV_FILE" ]; then
        print_message "$YELLOW" "Warning: $ENV_FILE not found. Using defaults."
    else
        print_message "$GREEN" "✓ $ENV_FILE found"
    fi
}

# Start services
start_services() {
    print_header "Starting Services"
    
    print_message "$YELLOW" "Building and starting containers..."
    docker compose -f "$COMPOSE_FILE" up -d --build
    
    echo ""
    print_message "$GREEN" "✓ Services started successfully!"
    
    # Wait a moment for services to initialize
    sleep 3
    
    show_status
    show_urls
}

# Stop services
stop_services() {
    print_header "Stopping Services"
    
    docker compose -f "$COMPOSE_FILE" down
    
    print_message "$GREEN" "✓ Services stopped"
}

# Restart services
restart_services() {
    print_header "Restarting Services"
    
    stop_services
    start_services
}

# Show logs
show_logs() {
    print_header "Showing Logs"
    
    print_message "$YELLOW" "Press Ctrl+C to exit logs"
    echo ""
    
    # Follow logs for all services
    docker compose -f "$COMPOSE_FILE" logs -f
}

# Show status
show_status() {
    print_header "Service Status"
    
    docker compose -f "$COMPOSE_FILE" ps
}

# Show access URLs
show_urls() {
    print_header "Access URLs"
    
    print_message "$GREEN" "🚀 Backend API: http://localhost:8080"
    print_message "$GREEN" "📊 Mongo Express: http://localhost:8081"
    print_message "$YELLOW" "   - Username: admin"
    print_message "$YELLOW" "   - Password: admin123"
    print_message "$GREEN" "🔴 Redis Commander: http://localhost:8082"
    
    echo ""
    print_message "$BLUE" "API Endpoints:"
    print_message "$BLUE" "   - Health: http://localhost:8080/health"
    print_message "$BLUE" "   - Ping: http://localhost:8080/ping"
    print_message "$BLUE" "   - Root: http://localhost:8080/"
    print_message "$BLUE" "   - Swagger: http://localhost:8080/swagger/index.html"
}

# Test the API
test_api() {
    print_header "Testing API"
    
    print_message "$YELLOW" "Waiting for API to be ready..."
    
    # Wait for backend to be healthy
    max_attempts=30
    attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if curl -s -f http://localhost:8080/health > /dev/null 2>&1; then
            echo ""
            print_message "$GREEN" "✓ API is healthy!"
            
            echo ""
            print_message "$YELLOW" "Testing endpoints..."
            echo ""
            
            print_message "$BLUE" "GET /ping:"
            curl -s http://localhost:8080/ping | jq '.' || echo ""
            
            echo ""
            print_message "$BLUE" "GET /:"
            curl -s http://localhost:8080/ | jq '.' || echo ""
            
            echo ""
            print_message "$BLUE" "GET /health:"
            curl -s http://localhost:8080/health | jq '.' || echo ""
            
            return 0
        fi
        
        attempt=$((attempt + 1))
        echo -n "."
        sleep 2
    done
    
    echo ""
    print_message "$RED" "Error: API did not become healthy within expected time"
    print_message "$YELLOW" "Check logs with: ./scripts/docker-run.sh logs"
    return 1
}

# Show help
show_help() {
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  start     - Start all services (default)"
    echo "  stop      - Stop all services"
    echo "  restart   - Restart all services"
    echo "  logs      - Show logs (follow mode)"
    echo "  status    - Show service status"
    echo "  test      - Test API health"
    echo "  help      - Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 start"
    echo "  $0 logs"
    echo "  $0 test"
}

# Main execution
main() {
    local command="${1:-start}"
    
    case "$command" in
        start)
            check_prerequisites
            start_services
            test_api
            ;;
        stop)
            stop_services
            ;;
        restart)
            check_prerequisites
            restart_services
            ;;
        logs)
            show_logs
            ;;
        status)
            show_status
            show_urls
            ;;
        test)
            test_api
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            print_message "$RED" "Unknown command: $command"
            echo ""
            show_help
            exit 1
            ;;
    esac
}

# Run main function
main "$@"