#!/bin/bash

set -e  # Exit on any error

echo "🚀 Deploying vLLM CPU inference to Kubernetes..."

# Check if kubectl is available and configured
echo "🔍 Checking prerequisites..."
if ! command -v kubectl &> /dev/null; then
    echo "❌ kubectl not found. Please install kubectl first."
    exit 1
fi

# Test cluster connectivity
echo "🔗 Testing cluster connectivity..."
if ! kubectl get nodes &> /dev/null; then
    echo "❌ Cannot connect to Kubernetes cluster."
    echo "For DigitalOcean, run: doctl kubernetes cluster kubeconfig save your-cluster-name"
    exit 1
fi

echo "✅ Connected to cluster:"
kubectl get nodes --no-headers | wc -l | xargs echo "   Nodes available:"

# Apply all Kubernetes manifests
echo "📦 Applying Kubernetes manifests..."
kubectl apply -f k8s/

echo "⏳ Waiting for deployment to be ready (this may take 2-5 minutes for model download)..."
kubectl wait --for=condition=available --timeout=600s deployment/vllm-cpu

echo "📊 Checking deployment status..."
kubectl get pods -l app=vllm-cpu
kubectl get services vllm-service

# Check if LoadBalancer got external IP (for DigitalOcean)
echo "🌐 Checking LoadBalancer status..."
EXTERNAL_IP=$(kubectl get service vllm-service -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")

if [ -n "$EXTERNAL_IP" ]; then
    echo "✅ LoadBalancer ready! External IP: $EXTERNAL_IP"
    echo "🔗 API available at: http://$EXTERNAL_IP:8000"
    echo ""
    echo "Test with:"
    echo "curl -X POST \"http://$EXTERNAL_IP:8000/v1/completions\" \\"
    echo "  -H \"Content-Type: application/json\" \\"
    echo "  -d '{\"model\": \"microsoft/DialoGPT-medium\", \"prompt\": \"Hello!\", \"max_tokens\": 50}'"
else
    echo "⏳ LoadBalancer IP pending... (DigitalOcean may take a few minutes)"
    echo "💡 You can also use port-forward: kubectl port-forward service/vllm-service 8000:8000"
fi

echo ""
echo "✅ Deployment completed!"
echo ""
echo "📋 Next steps:"
echo "1. Test with: ./test-api.sh"
echo "2. Check logs: kubectl logs -l app=vllm-cpu -f"
echo "3. Scale up: kubectl scale deployment vllm-cpu --replicas=2"