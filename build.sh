#!/bin/bash

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=========================================="
echo "Community Bus Kit - Build Script"
echo "=========================================="

build_and_dockerize() {
    local module_name=$1
    local module_path=$2
    local image_name=$3
    local jar_name=$4
    local max_retries=3
    local retry_count=0
    
    echo ""
    echo "Building and Dockerizing: $module_name"
    echo "Image: $image_name"
    
    # Build Maven project using Docker with retries
    echo "Step 1: Building Maven project..."
    while [ $retry_count -lt $max_retries ]; do
        docker run --rm \
            -v "$PROJECT_ROOT":/workspace \
            -v "$HOME/.m2:/root/.m2" \
            -w "/workspace/$module_name" \
            maven:3.9-eclipse-temurin-17 \
            mvn clean package -P LOCAL -DskipTests && break
        
        retry_count=$((retry_count + 1))
        if [ $retry_count -lt $max_retries ]; then
            echo "Build failed. Retrying ($retry_count/$((max_retries - 1)))..."
            sleep 5
        fi
    done
    
    if [ $retry_count -eq $max_retries ]; then
        echo "ERROR: Maven build failed after $max_retries attempts"
        return 1
    fi
    
    # Build Docker image
    echo "Step 2: Building Docker image..."
    docker build -t "$image_name" \
        -f "$module_path/Dockerfile" \
        --build-arg JAR_FILE="$module_name/target/$jar_name" \
        "$PROJECT_ROOT"
    
    echo "✓ $module_name Dockerized successfully"
}

build_app() {
    build_and_dockerize "bus-service-management-system" \
        "$PROJECT_ROOT/bus-service-management-system" \
        "community-bus-app:latest" \
        "bus-service-management-system.jar"
}

build_daily_batch() {
    build_and_dockerize "daily-bus-daiya-batch" \
        "$PROJECT_ROOT/daily-bus-daiya-batch" \
        "community-bus-daily-daiya-batch:latest" \
        "create-daily-bus-daiya-batch.jar"
}

build_gtfs_batch() {
    build_and_dockerize "output-gtfs-rt-batch" \
        "$PROJECT_ROOT/output-gtfs-rt-batch" \
        "community-bus-gtfs-rt-batch:latest" \
        "output-gtfs-rt-batch.jar"
}

build_all() {
    build_app
    build_daily_batch
    build_gtfs_batch
}

case "${1:-all}" in
    app)
        build_app
        ;;
    daily-batch)
        build_daily_batch
        ;;
    gtfs-batch)
        build_gtfs_batch
        ;;
    all)
        build_all
        ;;
    *)
        echo "Usage: $0 {app|daily-batch|gtfs-batch|all}"
        exit 1
        ;;
esac

echo ""
echo "=========================================="
echo "Build completed successfully!"
echo "=========================================="
