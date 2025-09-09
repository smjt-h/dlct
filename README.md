# Large Image DLC Timeout Test Project

This project creates a ~10GB Docker image to reproduce and test Docker Layer Caching (DLC) timeout issues with ECR.

## Project Structure

```
dlct/
├── Dockerfile          # Multi-stage build creating ~10GB image
├── app.py             # Simple test application
├── requirements.txt   # Python dependencies
├── build-test.sh      # Local testing script
├── .drone.yml         # Drone CI pipeline configurations
└── README.md          # This file
```

## Quick Start

### 1. Prerequisites

```bash
# Ensure Docker buildx is available
docker buildx version

# Login to ECR
aws ecr get-login-password --region us-west-2 | \
  docker login --username AWS --password-stdin 134185523792.dkr.ecr.us-west-2.amazonaws.com
```

### 2. Test Locally

```bash
# Make the build script executable
chmod +x build-test.sh

# Build locally to verify image size (~10GB)
./build-test.sh local

# Test different cache strategies
./build-test.sh no-export    # Safe: no cache export
./build-test.sh inline       # Safe: inline cache
./build-test.sh export       # Will likely timeout with large image
```

### 3. Test with Drone CI

The `.drone.yml` file contains 4 different pipeline configurations:

1. **`large-image-dlc-test`** - Default timeouts (will timeout)
2. **`large-image-dlc-test-with-increased-timeouts`** - Increased timeouts
3. **`large-image-dlc-test-inline-cache`** - Uses inline cache
4. **`large-image-no-cache-export`** - No cache export

## Expected Results

### Scenario 1: Default Cache Export (Will Timeout)
```yaml
cache_to:
  - type=registry,ref=...,mode=max
buildkit_response_header_timeout: "30s"  # Too short for 10GB
```
**Expected**: Timeout during "exporting cache to Harness" phase

### Scenario 2: Increased Timeouts
```yaml
buildkit_response_header_timeout: "600s"  # 10 minutes
```
**Expected**: May still timeout due to ECR limits and network constraints

### Scenario 3: Inline Cache (Recommended)
```yaml
cache_to:
  - type=inline
```
**Expected**: Should complete successfully

### Scenario 4: No Cache Export
```yaml
# Only cache_from, no cache_to
```
**Expected**: Should complete successfully

## Image Size Breakdown

The Dockerfile creates multiple layers totaling ~10GB:
- Stage 1: ~3GB (2GB zeros + 1GB random data)
- Stage 2: ~3GB (2GB zeros + 1GB random data) 
- Stage 3: ~3GB (2GB zeros + 1GB random data + packages)
- Stage 4: ~1GB (final layer + application)

## Reproducing the Issue

1. **Use the default pipeline** (`large-image-dlc-test`) - this will timeout
2. **Monitor the logs** - you'll see it gets stuck after:
   ```
   #XX pushing manifest for ... done
   #XX pushing layers done
   #XX exporting cache to Harness
   ```
3. **Compare with inline cache pipeline** - this should complete

## Solutions Tested

| Solution | Effectiveness | Notes |
|----------|---------------|-------|
| Increase timeouts | Partial | May help but not reliable for 10GB+ |
| Inline cache | ✅ High | Embeds cache in image, no separate export |
| No cache export | ✅ High | Fastest, but loses cache benefits |
| Local cache only | ✅ High | Good for single-node builds |

## Customization

To test with different image sizes, modify the `dd` commands in the Dockerfile:

```dockerfile
# For 5GB image
RUN dd if=/dev/zero of=large_file_1.bin bs=1M count=1024

# For 20GB image  
RUN dd if=/dev/zero of=large_file_1.bin bs=1M count=4096
```

## Cleanup

```bash
# Remove local test images
docker rmi dlc-test-large-image:local-test

# Clean up ECR repositories (optional)
aws ecr delete-repository --repository-name dlc-test-large-image --force
aws ecr delete-repository --repository-name dlc-test-cache --force
```
