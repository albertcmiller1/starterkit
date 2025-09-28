#!/bin/bash
set -e

# Parameters - Now receives full stack name
FRONTEND_PATH="$1"
S3_STACK="$2"       # Full stack name (e.g., flow-frontend-blue-dev-s3)
REGION="$3"

# Validate required parameters
[[ -z "$FRONTEND_PATH" ]] && { echo "Error: FRONTEND_PATH required"; exit 1; }
[[ -z "$S3_STACK" ]] && { echo "Error: S3_STACK required"; exit 1; }
[[ -z "$REGION" ]] && { echo "Error: REGION required"; exit 1; }

# Get S3 bucket name from the provided stack name
BUCKET_NAME=$(aws cloudformation describe-stacks \
    --stack-name "$S3_STACK" \
    --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='BucketName'].OutputValue" \
    --output text)

# Upload frontend build to S3
aws s3 sync "$FRONTEND_PATH/build" "s3://$BUCKET_NAME" \
    --region "$REGION" \
    --delete \
    --cache-control "no-cache" \
    --exclude "*.css" \
    --exclude "*.js" \
    --exclude "*.png" \
    --exclude "*.jpg" \
    --exclude "*.gif" \
    --exclude "*.svg" \
    --exclude "*.woff*" \
    --exclude "*.ttf" \
    --exclude "*.eot"

# Upload static assets with long-term caching
aws s3 sync "$FRONTEND_PATH/build" "s3://$BUCKET_NAME" \
    --region "$REGION" \
    --cache-control "public, max-age=31536000, immutable" \
    --include "*.css" \
    --include "*.js" \
    --include "*.png" \
    --include "*.jpg" \
    --include "*.gif" \
    --include "*.svg" \
    --include "*.woff*" \
    --include "*.ttf" \
    --include "*.eot"