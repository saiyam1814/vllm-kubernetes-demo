#!/bin/bash

set -e

# Test script for vLLM API
echo "🧪 Testing vLLM API..."

# Check if service is running
echo "📊 Checking service status..."
kubectl get pods -l app=vllm-cpu
kubectl get services vllm-service

# Try to get LoadBalancer IP first (for DigitalOcean)
EXTERNAL_IP=$(kubectl get service vllm-service -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")

if [ -n "$EXTERNAL_IP" ]; then
    echo "🌐 Using LoadBalancer IP: $EXTERNAL_IP"
    API_URL="http://$EXTERNAL_IP:8000"
    USE_PORT_FORWARD=false
else
    echo "🔗 LoadBalancer IP not available, using port-forward..."
    kubectl port-forward service/vllm-service 8000:8000 &
    PORT_FORWARD_PID=$!
    API_URL="http://localhost:8000"
    USE_PORT_FORWARD=true
    
    # Wait for port forward to establish
    sleep 5
fi

echo "🏥 Testing health endpoint..."
if curl -s --max-time 10 "$API_URL/health" > /dev/null; then
    echo "✅ Health check passed!"
else
    echo "❌ Health check failed. Service may still be starting..."
    if [ "$USE_PORT_FORWARD" = true ]; then
        kill $PORT_FORWARD_PID 2>/dev/null || true
    fi
    exit 1
fi

echo -e "\n📝 Testing completions endpoint..."
COMPLETION_RESULT=$(curl -s --max-time 30 -X POST "$API_URL/v1/completions" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "microsoft/DialoGPT-medium",
    "prompt": "Hello, how are you today?",
    "max_tokens": 50,
    "temperature": 0.7
  }')

if command -v jq &> /dev/null; then
    echo "$COMPLETION_RESULT" | jq '.'
else
    echo "$COMPLETION_RESULT"
fi

echo -e "\n💬 Testing chat completions endpoint..."
CHAT_RESULT=$(curl -s --max-time 30 -X POST "$API_URL/v1/chat/completions" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "microsoft/DialoGPT-medium",
    "messages": [
      {"role": "user", "content": "What is Kubernetes?"}
    ],
    "max_tokens": 100,
    "temperature": 0.7
  }')

if command -v jq &> /dev/null; then
    echo "$CHAT_RESULT" | jq '.'
else
    echo "$CHAT_RESULT"
fi

# Clean up port forward if used
if [ "$USE_PORT_FORWARD" = true ]; then
    kill $PORT_FORWARD_PID 2>/dev/null || true
fi

echo -e "\n✅ Test completed!"
echo -e "\n🔗 Your API is available at: $API_URL"