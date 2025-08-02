#!/bin/bash

set -e

# Configuration
IMAGE_NAME="saloni1814/vllm-cpu-demo"
TAG="latest"
FULL_IMAGE="${IMAGE_NAME}:${TAG}"

echo "🐳 Building Docker image: $FULL_IMAGE"

# Check if buildx is available
if ! docker buildx version > /dev/null 2>&1; then
    echo "❌ Docker buildx not available. Please update Docker Desktop."
    exit 1
fi

# Create buildx builder if it doesn't exist
if ! docker buildx inspect multiarch > /dev/null 2>&1; then
    echo "🔧 Creating multi-architecture builder..."
    docker buildx create --name multiarch --use
fi

# Build the image for AMD64 (x86_64) architecture
echo "🏗️  Building for AMD64 architecture (required for DigitalOcean nodes)..."
echo "📱 Note: Building from Mac M1 for x86_64 Linux servers"
docker buildx build --platform linux/amd64 -t $FULL_IMAGE . --load

echo "✅ Image built successfully!"

# Verify the architecture
echo "🔍 Verifying image architecture..."
docker inspect $FULL_IMAGE | grep -A 5 "Architecture" || echo "Architecture info not available"

# Test the image locally (optional)
echo "🧪 Testing image locally..."
docker run --rm -d -p 8001:8000 --name vllm-test $FULL_IMAGE

# Wait for container to start
sleep 10

# Test health endpoint
if curl -f http://localhost:8001/health > /dev/null 2>&1; then
    echo "✅ Local test passed!"
else
    echo "❌ Local test failed!"
fi

# Stop test container
docker stop vllm-test

# Push to registry
echo "📤 Pushing image to Docker Hub..."
docker push $FULL_IMAGE

echo "🎉 Image pushed successfully!"
echo "📋 To use this image:"
echo "   docker run -p 8000:8000 $FULL_IMAGE"
echo "   kubectl apply -f k8s/"