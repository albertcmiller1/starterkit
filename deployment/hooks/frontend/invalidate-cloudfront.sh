#!/bin/bash
set -e

# Parameters - Now receives full stack name
ENVIRONMENT="$1"
CF_STACK="$2"       # Full stack name (e.g., flow-frontend-blue-dev)
REGION="$3"

# Validate required parameters
[[ -z "$ENVIRONMENT" ]] && { echo "Error: ENVIRONMENT required"; exit 1; }
[[ -z "$CF_STACK" ]] && { echo "Error: CF_STACK required"; exit 1; }
[[ -z "$REGION" ]] && { echo "Error: REGION required"; exit 1; }

# Get CloudFront distribution ID from the provided stack name
DISTRIBUTION_ID=$(aws cloudformation describe-stacks \
    --stack-name "$CF_STACK" \
    --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='DistributionId'].OutputValue" \
    --output text \
    --no-cli-pager)

# Create invalidation
aws cloudfront create-invalidation \
    --distribution-id "$DISTRIBUTION_ID" \
    --paths "/*" \
    --region "$REGION" \
    --output text \
    --no-cli-pager

echo "CloudFront invalidation started for $ENVIRONMENT (Stack: $CF_STACK)"