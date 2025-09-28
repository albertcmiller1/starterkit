#!/bin/bash
set -e

# Parameters - Now receives full stack names
ENVIRONMENT="$1"
FRONTEND_PATH="$2"
COGNITO_STACK="$3"    # Full stack name (e.g., yertle-backend-cognito-dev)
API_STACK="$4"        # Full stack name (e.g., yertle-backend-apigateway-blue-dev)
REGION="$5"

# Validate required parameters
[[ -z "$ENVIRONMENT" ]] && { echo "Error: ENVIRONMENT required"; exit 1; }
[[ -z "$FRONTEND_PATH" ]] && { echo "Error: FRONTEND_PATH required"; exit 1; }
[[ -z "$COGNITO_STACK" ]] && { echo "Error: COGNITO_STACK required"; exit 1; }
[[ -z "$API_STACK" ]] && { echo "Error: API_STACK required"; exit 1; }
[[ -z "$REGION" ]] && { echo "Error: REGION required"; exit 1; }

# Get environment variables from AWS stacks using provided stack names
USER_POOL_ID=$(aws cloudformation describe-stacks \
    --stack-name "$COGNITO_STACK" \
    --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='UserPoolId'].OutputValue" \
    --output text)

USER_POOL_CLIENT_ID=$(aws cloudformation describe-stacks \
    --stack-name "$COGNITO_STACK" \
    --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='UserPoolClientId'].OutputValue" \
    --output text)

API_ENDPOINT=$(aws cloudformation describe-stacks \
    --stack-name "$API_STACK" \
    --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='ApiEndpoint'].OutputValue" \
    --output text)

# Create .env file
ENV_FILE="$FRONTEND_PATH/.env"
[[ "$ENVIRONMENT" != "dev" ]] && ENV_FILE="$FRONTEND_PATH/.env.$ENVIRONMENT"

cat > "$ENV_FILE" << EOF
REACT_APP_USER_POOL_ID=$USER_POOL_ID
REACT_APP_USER_POOL_CLIENT_ID=$USER_POOL_CLIENT_ID
REACT_APP_CRUD_API_ENDPOINT=$API_ENDPOINT
REACT_APP_AWS_REGION=$REGION
EOF

echo "Frontend .env file updated for $ENVIRONMENT (API: $API_STACK)"