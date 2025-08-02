# DigitalOcean Kubernetes Setup Guide

## 🚀 One-Command Deployment

If you have a DigitalOcean Kubernetes cluster, this is all you need:

```bash
# 1. Connect to your cluster
doctl kubernetes cluster kubeconfig save your-cluster-name

# 2. Deploy everything
./deploy.sh

# 3. Test it
./test-api.sh
```

That's it! 🎉

## 📋 Step-by-Step Breakdown

### 1. Prerequisites
- DigitalOcean account with Kubernetes cluster
- `doctl` CLI installed
- `kubectl` installed

### 2. Cluster Connection
```bash
# List your clusters
doctl kubernetes cluster list

# Connect to your cluster
doctl kubernetes cluster kubeconfig save your-cluster-name

# Verify connection
kubectl get nodes
```

### 3. Deploy vLLM
```bash
./deploy.sh
```

This script will:
- ✅ Check cluster connectivity
- ✅ Deploy vLLM with CPU optimization
- ✅ Create LoadBalancer service
- ✅ Wait for deployment to be ready
- ✅ Show you the external IP

### 4. Access Your API

**Option A: LoadBalancer (Automatic)**
```bash
# DigitalOcean will assign an external IP
curl -X POST "http://YOUR_EXTERNAL_IP:8000/v1/completions" \
  -H "Content-Type: application/json" \
  -d '{"model": "microsoft/DialoGPT-medium", "prompt": "Hello!", "max_tokens": 50}'
```

**Option B: Port Forward (Backup)**
```bash
kubectl port-forward service/vllm-service 8000:8000
curl -X POST "http://localhost:8000/v1/completions" \
  -H "Content-Type: application/json" \
  -d '{"model": "microsoft/DialoGPT-medium", "prompt": "Hello!", "max_tokens": 50}'
```

## 🔧 DigitalOcean Specific Features

### LoadBalancer Integration
- Automatically gets external IP
- No manual networking setup needed
- Works with DigitalOcean's cloud controller

### Node Resources
```bash
# Check your node capacity
kubectl describe nodes

# Recommended: 2+ CPU cores, 4GB+ RAM per node
```

### Scaling
```bash
# Scale your deployment
kubectl scale deployment vllm-cpu --replicas=2

# Scale your cluster (if needed)
doctl kubernetes cluster node-pool resize your-cluster-name your-pool-name --count 3
```

## 🐛 Troubleshooting

### LoadBalancer Pending
```bash
# Check LoadBalancer status
kubectl get services vllm-service

# If stuck in "Pending", check DigitalOcean console
# or use port-forward as backup
```

### Pod Not Starting
```bash
# Check pod logs
kubectl logs -l app=vllm-cpu

# Common issues:
# - Insufficient memory (increase node size)
# - Model download timeout (wait longer)
```

### Connection Issues
```bash
# Verify kubeconfig
kubectl config current-context

# Re-download kubeconfig if needed
doctl kubernetes cluster kubeconfig save your-cluster-name --set-current-context
```

## 💰 Cost Optimization

### Recommended Node Configuration
- **Basic Demo**: 2 vCPU, 4GB RAM ($24/month)
- **Production**: 4 vCPU, 8GB RAM ($48/month)

### Auto-scaling
```bash
# Enable HPA (included in deployment)
kubectl get hpa vllm-cpu-hpa

# This will scale pods based on CPU usage
```

## 🎯 What You Get

After running `./deploy.sh`, you'll have:
- ✅ vLLM server running on your DigitalOcean cluster
- ✅ External LoadBalancer IP for public access
- ✅ OpenAI-compatible API endpoints
- ✅ Auto-scaling based on load
- ✅ Health checks and monitoring

Perfect for demos, development, or production workloads!