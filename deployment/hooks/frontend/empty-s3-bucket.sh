#!/bin/bash
set -e

# Parameters
S3_STACK="$1"
REGION="$2"

# Validate required parameters
[[ -z "$S3_STACK" ]] && { echo "Error: S3_STACK required"; exit 1; }
[[ -z "$REGION" ]] && { echo "Error: REGION required"; exit 1; }

echo "Emptying S3 bucket for stack: $S3_STACK"

# Get S3 bucket name from the provided stack name
BUCKET_NAME=$(aws cloudformation describe-stacks \
    --stack-name "$S3_STACK" \
    --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='BucketName'].OutputValue" \
    --output text \
    --no-cli-pager 2>/dev/null || echo "")

if [[ -z "$BUCKET_NAME" ]]; then
    echo "Warning: Could not find bucket name for stack $S3_STACK"
    exit 0
fi

echo "Found bucket: $BUCKET_NAME"

# Check if bucket exists
if ! aws s3api head-bucket --bucket "$BUCKET_NAME" --region "$REGION" --no-cli-pager 2>/dev/null; then
    echo "Bucket $BUCKET_NAME does not exist, skipping"
    exit 0
fi

# Check if versioning is enabled
VERSIONING=$(aws s3api get-bucket-versioning \
    --bucket "$BUCKET_NAME" \
    --region "$REGION" \
    --query "Status" \
    --output text \
    --no-cli-pager 2>/dev/null || echo "")

if [[ "$VERSIONING" == "Enabled" ]]; then
    echo "Versioning is enabled, deleting all object versions..."
    
    # Get total count for summary
    TOTAL_VERSIONS=$(aws s3api list-object-versions \
        --bucket "$BUCKET_NAME" \
        --region "$REGION" \
        --output json \
        --no-cli-pager 2>/dev/null | \
    jq -r '(.Versions // []) + (.DeleteMarkers // []) | length' 2>/dev/null || echo "0")
    
    echo "Found $TOTAL_VERSIONS versions to delete..."
    
    # Delete all versions silently
    aws s3api list-object-versions \
        --bucket "$BUCKET_NAME" \
        --region "$REGION" \
        --output json \
        --no-cli-pager 2>/dev/null | \
    jq -r '.Versions[]?, .DeleteMarkers[]? | "\(.Key) \(.VersionId)"' | \
    while read key version_id; do
        if [[ -n "$key" && -n "$version_id" ]]; then
            aws s3api delete-object \
                --bucket "$BUCKET_NAME" \
                --key "$key" \
                --version-id "$version_id" \
                --region "$REGION" \
                --no-cli-pager >/dev/null 2>&1 || true
        fi
    done
else
    echo "Deleting all objects from bucket..."
    # Simple recursive delete for non-versioned bucket
    aws s3 rm "s3://$BUCKET_NAME" --recursive --region "$REGION" --no-cli-pager >/dev/null 2>&1 || true
fi

echo "Successfully emptied bucket: $BUCKET_NAME"