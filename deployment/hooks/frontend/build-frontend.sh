#!/bin/bash
set -e

# Parameters
ENVIRONMENT="$1"
FRONTEND_PATH="$2"
BUILD_COMMAND="$3"

# Validate required parameters
[[ -z "$ENVIRONMENT" ]] && { echo "Error: ENVIRONMENT required"; exit 1; }
[[ -z "$FRONTEND_PATH" ]] && { echo "Error: FRONTEND_PATH required"; exit 1; }
[[ -z "$BUILD_COMMAND" ]] && { echo "Error: BUILD_COMMAND required"; exit 1; }

# Build the frontend
cd "$FRONTEND_PATH"
npm run "$BUILD_COMMAND"
cd - >/dev/null

echo "Frontend build completed for $ENVIRONMENT"