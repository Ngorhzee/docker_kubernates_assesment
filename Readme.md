# 🚀 MuchTodo - Complete Containerization Guide

A comprehensive guide to containerizing and deploying the MuchTodo Golang API using Docker and Kubernetes.

## 📋 Table of Contents

1. [Project Overview](#project-overview)
2. [Prerequisites](#prerequisites)
3. [Project Structure](#project-structure)
4. [Phase 1: Docker Setup](#phase-1-docker-setup)
5. [Phase 2: Kubernetes Deployment](#phase-2-kubernetes-deployment)
6. [Testing & Verification](#testing--verification)
7. [Troubleshooting](#troubleshooting)
8. [Architecture Diagram](#architecture-diagram)

---

## 🎯 Project Overview

**MuchTodo** is a task management API built with Golang that uses MongoDB for data storage and Redis for caching. This project demonstrates modern DevOps practices by containerizing the application and deploying it to Kubernetes.

**Technology Stack:**
- **Backend**: Golang 1.23
- **Database**: MongoDB 8.0
- **Cache**: Redis 7.2
- **Container Runtime**: Docker
- **Orchestration**: Kubernetes (Kind for local development)

---

## ✅ Prerequisites

### Required Software

1. **Docker** (20.10 or later)
   ```bash
   # Install Docker Desktop
   # macOS: https://docs.docker.com/desktop/install/mac-install/
   # Windows: https://docs.docker.com/desktop/install/windows-install/
   # Linux: https://docs.docker.com/engine/install/
   
   # Verify installation
   docker --version
   docker compose version
   ```

2. **Kubectl** (Kubernetes CLI)
   ```bash
   # macOS
   brew install kubectl
   
   # Windows (Chocolatey)
   choco install kubernetes-cli
   
   # Linux
   curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
   
   # Verify installation
   kubectl version --client
   ```

3. **Kind** (Kubernetes in Docker)
   ```bash
   # macOS
   brew install kind
   
   # Windows (Chocolatey)
   choco install kind
   
   # Linux
   curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.20.0/kind-linux-amd64
   chmod +x ./kind
   sudo mv ./kind /usr/local/bin/kind
   
   # Verify installation
   kind --version
   ```

4. **Git**
   ```bash
   git --version
   ```

### Optional Tools

- **jq** - JSON processor for testing API responses
- **curl** - HTTP client for testing endpoints

---

## 📁 Project Structure

```
much-to-do-containerized/
├── Dockerfile                    # Multi-stage Docker build
├── .dockerignore                 # Files to exclude from Docker context
├── docker-compose.yml            # Local development setup
├── kubernetes/                   # Kubernetes manifests
│   ├── namespace.yaml           # Namespace definition
│   ├── mongodb/                 # MongoDB resources
│   │   ├── mongodb-secret.yaml
│   │   ├── mongodb-configmap.yaml
│   │   ├── mongodb-pvc.yaml
│   │   ├── mongodb-deployment.yaml
│   │   └── mongodb-service.yaml
│   ├── backend/                 # Backend API resources
│   │   ├── backend-secret.yaml
│   │   ├── backend-configmap.yaml
│   │   ├── backend-deployment.yaml
│   │   └── backend-service.yaml
│   └── ingress.yaml             # Ingress configuration
├── scripts/                      # Automation scripts
│   ├── docker-build.sh          # Build Docker image
│   ├── docker-run.sh            # Run with Docker Compose
│   ├── k8s-deploy.sh            # Deploy to Kubernetes
│   └── k8s-cleanup.sh           # Clean up Kubernetes resources
├── evidence/                     # Screenshots and documentation
└── README.md                     # This file
```

---

## 🐳 Phase 1: Docker Setup

### Understanding Docker Components

**Dockerfile** - The Blueprint
- Defines how to build your application image
- Uses multi-stage build for optimization
- Creates a minimal runtime image (~20MB vs ~800MB)

**docker-compose.yml** - The Orchestrator
- Runs multiple containers together
- Handles networking between containers
- Manages persistent storage (volumes)

### Step 1: Build the Docker Image

```bash
# Run the build script
./scripts/docker-build.sh

# Or build manually
docker build -t muchtodo-backend:1.0 .
```

**What this does:**
1. Compiles the Go application in a builder container
2. Creates a minimal runtime image with just the binary
3. Implements security best practices (non-root user)
4. Adds health checks

**Expected output:**
```
✓ Docker is installed
✓ Dockerfile found
✓ Image built successfully!
Image Size: ~20MB
```

### Step 2: Run with Docker Compose

```bash
# Start all services
./scripts/docker-run.sh start

# Or use Docker Compose directly
docker compose up -d
```

**What this starts:**
- MongoDB database (port 27017)
- Redis cache (port 6379)
- Backend API (port 8080)
- Mongo Express UI (port 8081)
- Redis Commander UI (port 8082)

**Access URLs:**
- Backend API: http://localhost:8080
- Health check: http://localhost:8080/health
- Mongo Express: http://localhost:8081 (admin/admin123)
- Redis Commander: http://localhost:8082

### Step 3: Test the Application

```bash
# Test API health
curl http://localhost:3000/health

# Test ping endpoint
curl http://localhost:3000/ping

# Expected response
{"message":"pong"}
```

### Step 4: View Logs

```bash
# View logs for all services
./scripts/docker-run.sh logs

# Or for specific service
docker compose logs -f backend
```

### Step 5: Stop Services

```bash
# Stop all services
./scripts/docker-run.sh stop

# Or
docker compose down
```

---

## ☸️ Phase 2: Kubernetes Deployment

### Understanding Kubernetes Components

**Namespace** - Isolation
- Creates a virtual cluster within your cluster
- Keeps MuchTodo resources separate from other apps

**ConfigMaps & Secrets** - Configuration
- ConfigMaps: Non-sensitive configuration (port numbers, feature flags)
- Secrets: Sensitive data (passwords, API keys) - base64 encoded

**Deployments** - Application Management
- Manages Pods (containers)
- Handles scaling (run multiple replicas)
- Performs rolling updates (zero-downtime deployments)
- Self-healing (restarts failed Pods)

**Services** - Networking
- Provides stable DNS names for Pods
- Load balances traffic across replicas
- Types: ClusterIP (internal), NodePort (external), LoadBalancer (cloud)

**Ingress** - External Access
- Smart reverse proxy
- Routes HTTP/HTTPS traffic to services
- Provides clean URLs (http://muchtodo.local vs http://localhost:30080)

**PersistentVolumeClaims** - Storage
- Requests persistent storage for databases
- Data survives Pod restarts/deletions

### Step 1: Create Kind Cluster

```bash
# Create a Kind cluster
kind create cluster --name muchtodo-cluster

# Verify cluster is running
kubectl cluster-info --context kind-muchtodo-cluster
```

**What is Kind?**
Kind (Kubernetes IN Docker) runs a Kubernetes cluster inside Docker containers. Perfect for local development and testing.

### Step 2: Deploy to Kubernetes

```bash
# Run the deployment script
./scripts/k8s-deploy.sh
```

**What this does:**
1. Checks prerequisites (kubectl, Kind, Docker image)
2. Loads Docker image into Kind cluster
3. Creates namespace `muchtodo`
4. Deploys MongoDB with persistent storage
5. Deploys Backend API (2 replicas for high availability)
6. Sets up Ingress controller
7. Creates Ingress resource for external access
8. Tests the deployment

**Deployment order matters:**
```
Namespace
    ↓
Secrets & ConfigMaps
    ↓
PersistentVolumeClaim
    ↓
MongoDB Deployment → MongoDB Service
    ↓
Backend Deployment → Backend Service
    ↓
Ingress
```

### Step 3: Verify Deployment

```bash
# Check all resources
kubectl get all -n muchtodo

# Check Pods (should see 1 MongoDB + 2 Backend Pods)
kubectl get pods -n muchtodo

# Check Services
kubectl get services -n muchtodo

# Check Ingress
kubectl get ingress -n muchtodo
```

**Expected output:**
```
NAME                                   READY   STATUS    RESTARTS   AGE
pod/mongodb-deployment-xxxxx           1/1     Running   0          2m
pod/backend-deployment-xxxxx-1         1/1     Running   0          1m
pod/backend-deployment-xxxxx-2         1/1     Running   0          1m
```

### Step 4: Access the Application

**Option 1: NodePort (Direct Access)**
```bash
# Find NodePort
kubectl get service backend-nodeport -n muchtodo

# Access at
http://localhost:30080
```

**Option 2: Ingress (Recommended)**
```bash
# Add to /etc/hosts (macOS/Linux)
echo "127.0.0.1 muchtodo.local" | sudo tee -a /etc/hosts

# Windows: Add to C:\Windows\System32\drivers\etc\hosts
127.0.0.1 muchtodo.local

# Access at
http://muchtodo.local
```

### Step 5: Test Kubernetes Deployment

```bash
# Health check
curl http://localhost:30080/health

# Or via Ingress
curl http://muchtodo.local/health

# Test auto-healing: Delete a Pod and watch it recreate
kubectl delete pod -n muchtodo -l app=backend
kubectl get pods -n muchtodo -w
```

---

## 🧪 Testing & Verification

### Docker Testing

```bash
# 1. Start services
./scripts/docker-run.sh start

# 2. Test health endpoint
curl http://localhost:8080/health

# 3. Test ping endpoint
curl http://localhost:8080/ping

# 4. Check container status
docker compose ps

# 5. View logs
docker compose logs backend

# 6. Access MongoDB UI
# Open browser: http://localhost:8081
# Username: admin
# Password: admin123
```

### Kubernetes Testing

```bash
# 1. Check deployment status
kubectl get deployments -n muchtodo

# 2. Check Pod health
kubectl get pods -n muchtodo

# 3. Test API via NodePort
curl http://localhost:30080/health

# 4. Test API via Ingress
curl http://muchtodo.local/health

# 5. View Pod logs
kubectl logs -n muchtodo -l app=backend -f

# 6. Execute command in Pod
kubectl exec -it -n muchtodo deployment/backend-deployment -- /bin/sh

# 7. Port forward for debugging
kubectl port-forward -n muchtodo service/backend-service 8080:8080
```

### Load Testing (Optional)

```bash
# Install Apache Bench
sudo apt-get install apache2-utils  # Linux
brew install ab                       # macOS

# Run load test
ab -n 1000 -c 10 http://localhost:30080/ping

# Test scaling
kubectl scale deployment backend-deployment -n muchtodo --replicas=5
kubectl get pods -n muchtodo -w
```

---

## 🔧 Troubleshooting

### Docker Issues

**Problem: Container won't start**
```bash
# Check logs
docker compose logs backend

# Common issues:
# 1. Port already in use
sudo lsof -i :8080  # Find what's using port 8080
# Kill the process or change port in docker-compose.yml

# 2. MongoDB connection failed
# Ensure MongoDB is healthy
docker compose ps mongodb
docker compose logs mongodb
```

**Problem: Can't connect to MongoDB**
```bash
# Verify network
docker network ls
docker network inspect muchtodo_muchtodo-network

# Test connection from backend container
docker compose exec backend ping mongodb
```

### Kubernetes Issues

**Problem: Pods stuck in Pending**
```bash
# Check Pod events
kubectl describe pod <pod-name> -n muchtodo

# Common causes:
# 1. Image pull failure
# 2. Insufficient resources
# 3. PVC not bound

# Check PVC status
kubectl get pvc -n muchtodo
```

**Problem: Pods CrashLoopBackOff**
```bash
# View logs
kubectl logs -n muchtodo <pod-name>

# Check previous logs (if Pod restarted)
kubectl logs -n muchtodo <pod-name> --previous

# Common issues:
# 1. Application error (check logs)
# 2. Missing environment variables
# 3. Can't connect to MongoDB

# Verify secrets and configmaps
kubectl get secrets -n muchtodo
kubectl get configmaps -n muchtodo
```

**Problem: Can't access via Ingress**
```bash
# Check Ingress controller is running
kubectl get pods -n ingress-nginx

# Check Ingress resource
kubectl describe ingress muchtodo-ingress -n muchtodo

# Verify hosts file
cat /etc/hosts | grep muchtodo.local

# Test Ingress controller directly
kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 8080:80
curl http://localhost:8080 -H "Host: muchtodo.local"
```

**Problem: MongoDB data lost after restart**
```bash
# Check PVC is bound
kubectl get pvc -n muchtodo

# Verify PV
kubectl get pv

# Check volume mount in Pod
kubectl describe pod -n muchtodo -l app=mongodb
```

### General Debugging Commands

```bash
# Get all resources in namespace
kubectl get all -n muchtodo

# Describe any resource
kubectl describe <resource-type> <resource-name> -n muchtodo

# Execute shell in container
kubectl exec -it -n muchtodo <pod-name> -- /bin/sh

# Copy files from Pod
kubectl cp muchtodo/<pod-name>:/path/to/file /local/path

# Watch resources in real-time
kubectl get pods -n muchtodo -w

# Check resource usage
kubectl top pods -n muchtodo
kubectl top nodes
```

---

## 🏗️ Architecture Diagram

### Docker Compose Architecture

```
┌─────────────────────────────────────────────────┐
│           Docker Host (Your Computer)           │
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │      Network: muchtodo-network             │ │
│  │                                            │ │
│  │  ┌────────────┐      ┌─────────────────┐ │ │
│  │  │  MongoDB   │◄─────│   Backend API   │ │ │
│  │  │  :27017    │      │     :8080       │ │ │
│  │  └─────┬──────┘      └────────┬────────┘ │ │
│  │        │                      │          │ │
│  │        │  ┌───────────────┐   │          │ │
│  │        └──│     Redis     │◄──┘          │ │
│  │           │     :6379     │              │ │
│  │           └───────────────┘              │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  Volumes (Persistent):                          │
│  - mongodb-data                                 │
│  - redis-data                                   │
└─────────────────────────────────────────────────┘
         ↑
         │ Port Mapping
         │
    Your Browser
    localhost:8080
```

### Kubernetes Architecture

```
┌──────────────────────────────────────────────────────────┐
│              Kubernetes Cluster (Kind)                   │
│                                                          │
│  ┌────────────────────────────────────────────────────┐ │
│  │        Namespace: muchtodo                         │ │
│  │                                                    │ │
│  │  ┌──────────────────────────────────────────────┐ │ │
│  │  │         MongoDB Deployment                    │ │ │
│  │  │  ┌────────────────────────────────────────┐  │ │ │
│  │  │  │  Pod: mongodb-xxxxx                    │  │ │ │
│  │  │  │  ┌──────────┐  ┌──────────────────┐   │  │ │ │
│  │  │  │  │MongoDB   │  │  PVC: 2Gi        │   │  │ │ │
│  │  │  │  │Container │  │  (Persistent)    │   │  │ │ │
│  │  │  │  └──────────┘  └──────────────────┘   │  │ │ │
│  │  │  └────────────────────────────────────────┘  │ │ │
│  │  │                                              │ │ │
│  │  │  Service: mongodb-service (ClusterIP)       │ │ │
│  │  └──────────────────────────────────────────────┘ │ │
│  │                         ↑                          │ │
│  │                         │                          │ │
│  │  ┌──────────────────────┴────────────────────────┐ │ │
│  │  │         Backend Deployment (2 replicas)       │ │ │
│  │  │  ┌────────────────┐  ┌────────────────┐     │ │ │
│  │  │  │ Pod: backend-1 │  │ Pod: backend-2 │     │ │ │
│  │  │  │ ┌────────────┐ │  │ ┌────────────┐ │     │ │ │
│  │  │  │ │Backend API │ │  │ │Backend API │ │     │ │ │
│  │  │  │ │:8080       │ │  │ │:8080       │ │     │ │ │
│  │  │  │ └────────────┘ │  │ └────────────┘ │     │ │ │
│  │  │  └────────────────┘  └────────────────┘     │ │ │
│  │  │                                              │ │ │
│  │  │  Service: backend-service (ClusterIP)       │ │ │
│  │  │  Service: backend-nodeport (NodePort 30080) │ │ │
│  │  └──────────────────────────────────────────────┘ │ │
│  │                         ↑                          │ │
│  │  ┌──────────────────────┴────────────────────────┐ │ │
│  │  │               Ingress                         │ │ │
│  │  │  Route: muchtodo.local → backend-service     │ │ │
│  │  └──────────────────────────────────────────────┘ │ │
│  └────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────┘
                ↑                           ↑
                │                           │
         Via Ingress                  Via NodePort
    muchtodo.local:80            localhost:30080
```

---

## 📚 Additional Resources

### Learning Resources

- [Docker Documentation](https://docs.docker.com/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Kind Documentation](https://kind.sigs.k8s.io/)
- [Docker Compose Reference](https://docs.docker.com/compose/compose-file/)
- [Kubernetes Best Practices](https://kubernetes.io/docs/concepts/configuration/overview/)

### Tools

- [Docker Desktop](https://www.docker.com/products/docker-desktop)
- [Lens](https://k8slens.dev/) - Kubernetes IDE
- [k9s](https://k9scli.io/) - Terminal UI for Kubernetes
- [Portainer](https://www.portainer.io/) - Docker management UI

---

## 🎓 What You Learned

### Docker Concepts
✅ Multi-stage builds for optimization
✅ Docker Compose for multi-container apps
✅ Container networking and volumes
✅ Health checks and restart policies
✅ Security best practices (non-root users)

### Kubernetes Concepts
✅ Pods, Deployments, and Services
✅ ConfigMaps and Secrets for configuration
✅ PersistentVolumeClaims for storage
✅ Ingress for external access
✅ Health probes (liveness, readiness, startup)
✅ Resource limits and requests
✅ High availability with multiple replicas

### DevOps Practices
✅ Infrastructure as Code (IaC)
✅ Automation with shell scripts
✅ Declarative configuration
✅ Self-healing and auto-scaling
✅ Zero-downtime deployments
✅ Monitoring and debugging

---

## 📝 Next Steps

1. **Add Redis to Kubernetes**
   - Create Redis manifests (similar to MongoDB)
   - Update backend ConfigMap to use Redis service

2. **Implement CI/CD**
   - Set up GitHub Actions or GitLab CI
   - Automate image building and deployment
   - Add automated testing

3. **Production Readiness**
   - Use managed Kubernetes (EKS, GKE, AKS)
   - Implement TLS/SSL for Ingress
   - Set up monitoring (Prometheus + Grafana)
   - Implement logging (ELK stack or Loki)
   - Use external secrets management (HashiCorp Vault)
   - Implement network policies
   - Add resource quotas

4. **Advanced Features**
   - Horizontal Pod Autoscaling (HPA)
   - StatefulSets for databases
   - Helm charts for easier deployment
   - Service mesh (Istio, Linkerd)

---

## 📄 License

This project is for educational purposes.

---

## 👏 Credits

Created as part of DevOps learning journey. Special thanks to the open-source community for amazing tools and documentation.

---

**Happy Containerizing! 🐳☸️**