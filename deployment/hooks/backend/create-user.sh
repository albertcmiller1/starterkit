#!/bin/bash
set -e

# Parameters
USER_EMAIL="$1"
USER_PASSWORD="$2"
COGNITO_STACK="$3"
REGION="$4"

# Validate required parameters
[[ -z "$USER_EMAIL" ]] && { echo "Error: USER_EMAIL required"; exit 1; }
[[ -z "$USER_PASSWORD" ]] && { echo "Error: USER_PASSWORD required"; exit 1; }
[[ -z "$COGNITO_STACK" ]] && { echo "Error: COGNITO_STACK required"; exit 1; }
[[ -z "$REGION" ]] && { echo "Error: REGION required"; exit 1; }


# Get User Pool ID from stack
USER_POOL_ID=$(aws cloudformation describe-stacks \
    --stack-name "$COGNITO_STACK" \
    --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='UserPoolId'].OutputValue" \
    --output text \
    --no-cli-pager)

# Create user in Cognito
aws cognito-idp admin-create-user \
    --user-pool-id "$USER_POOL_ID" \
    --username "$USER_EMAIL" \
    --temporary-password "TempPass123!" \
    --message-action SUPPRESS \
    --region "$REGION" \
    --no-cli-pager

# Set permanent password
aws cognito-idp admin-set-user-password \
    --user-pool-id "$USER_POOL_ID" \
    --username "$USER_EMAIL" \
    --password "$USER_PASSWORD" \
    --permanent \
    --region "$REGION" \
    --no-cli-pager

echo "User $USER_EMAIL created and password set"