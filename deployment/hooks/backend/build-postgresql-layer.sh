#!/bin/bash
set -e

# Parameters
ENVIRONMENT="$1"
LAYER_PATH="$2"
PYTHON_VERSION="$3"

# Validate required parameters
[[ -z "$ENVIRONMENT" ]] && { echo "Error: ENVIRONMENT required"; exit 1; }
[[ -z "$LAYER_PATH" ]] && { echo "Error: LAYER_PATH required"; exit 1; }
[[ -z "$PYTHON_VERSION" ]] && { echo "Error: PYTHON_VERSION required"; exit 1; }

# Build PostgreSQL layer with Docker
cd "$LAYER_PATH"
rm -rf python
docker run --platform linux/amd64 --rm \
    -v "$(pwd)":/var/task \
    -w /var/task \
    "public.ecr.aws/sam/build-python${PYTHON_VERSION}" \
    pip install -r requirements.txt -t python/
cd - >/dev/null

echo "PostgreSQL layer built for $ENVIRONMENT"