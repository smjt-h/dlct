#!/bin/bash

# Build script for testing DLC timeout issues with large images
# This script allows you to test different scenarios locally

set -e

REGISTRY="134185523792.dkr.ecr.us-west-2.amazonaws.com"
IMAGE_NAME="dlc-test-large-image"
CACHE_REF="${REGISTRY}/dlc-test-cache:buildcache"

echo "=== Large Image DLC Test Build Script ==="
echo "This will build a ~10GB Docker image to test cache export timeouts"
echo ""

# Function to build with different cache strategies
build_with_cache_export() {
    echo "Building with cache export (will likely timeout)..."
    docker buildx build \
        --platform linux/amd64 \
        --cache-from type=registry,ref=${CACHE_REF} \
        --cache-to type=registry,ref=${CACHE_REF},mode=max \
        --tag ${REGISTRY}/${IMAGE_NAME}:test-export \
        --push \
        .
}

build_with_inline_cache() {
    echo "Building with inline cache (should work)..."
    docker buildx build \
        --platform linux/amd64 \
        --cache-from type=registry,ref=${REGISTRY}/${IMAGE_NAME}:test-inline \
        --cache-to type=inline \
        --tag ${REGISTRY}/${IMAGE_NAME}:test-inline \
        --push \
        .
}

build_no_cache_export() {
    echo "Building with no cache export (should work)..."
    docker buildx build \
        --platform linux/amd64 \
        --cache-from type=registry,ref=${CACHE_REF} \
        --tag ${REGISTRY}/${IMAGE_NAME}:test-no-export \
        --push \
        .
}

build_local_only() {
    echo "Building locally (for size verification)..."
    docker buildx build \
        --platform linux/amd64 \
        --tag ${IMAGE_NAME}:local-test \
        --load \
        .
    
    echo "Checking image size..."
    docker images ${IMAGE_NAME}:local-test
}

# Check if buildx is available
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed or not in PATH"
    exit 1
fi

if ! docker buildx version &> /dev/null; then
    echo "Error: Docker buildx is not available"
    exit 1
fi

# Parse command line arguments
case "${1:-help}" in
    "export")
        build_with_cache_export
        ;;
    "inline")
        build_with_inline_cache
        ;;
    "no-export")
        build_no_cache_export
        ;;
    "local")
        build_local_only
        ;;
    "all")
        echo "Running all test scenarios..."
        build_local_only
        echo ""
        build_no_cache_export
        echo ""
        build_with_inline_cache
        echo ""
        echo "Skipping cache export test (likely to timeout)"
        echo "Run './build-test.sh export' to test cache export timeout"
        ;;
    *)
        echo "Usage: $0 [export|inline|no-export|local|all]"
        echo ""
        echo "  export     - Test with cache export (will likely timeout)"
        echo "  inline     - Test with inline cache (recommended)"
        echo "  no-export  - Test with cache import only"
        echo "  local      - Build locally to verify image size"
        echo "  all        - Run all tests except export"
        echo ""
        echo "Make sure you're logged into ECR first:"
        echo "  aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin ${REGISTRY}"
        exit 1
        ;;
esac

echo "Build completed successfully!"
