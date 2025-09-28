#!/bin/bash
set -e

# Parameters - Now receives full stack names
ENVIRONMENT="$1"
TEST_PATH="$2"
VERBOSE="$3"
ADMIN_EMAIL="$4"
ADMIN_PASSWORD="$5"
COGNITO_STACK="$6"    # Full stack name (e.g., yertle-backend-cognito-dev)
APIGATEWAY_STACK="$7" # Full stack name (e.g., yertle-backend-apigateway-blue-dev)
REGION="$8"

# Validate required parameters
# [[ -z "$ENVIRONMENT" ]] && { echo "Error: ENVIRONMENT required"; exit 1; }
# [[ -z "$TEST_PATH" ]] && { echo "Error: TEST_PATH required"; exit 1; }
# [[ -z "$ADMIN_EMAIL" ]] && { echo "Error: ADMIN_EMAIL required"; exit 1; }
# [[ -z "$ADMIN_PASSWORD" ]] && { echo "Error: ADMIN_PASSWORD required"; exit 1; }
# [[ -z "$COGNITO_STACK" ]] && { echo "Error: COGNITO_STACK required"; exit 1; }
# [[ -z "$APIGATEWAY_STACK" ]] && { echo "Error: APIGATEWAY_STACK required"; exit 1; }
# [[ -z "$REGION" ]] && { echo "Error: REGION required"; exit 1; }

# # Set up test environment
# export TESTING_ENV='live'
# export FLOW_TEST_ENVIRONMENT="$ENVIRONMENT"
# export FLOW_ADMIN_EMAIL="$ADMIN_EMAIL"
# export FLOW_ADMIN_PASSWORD="$ADMIN_PASSWORD"
# export AWS_DEFAULT_REGION="$REGION"
# export FLOW_AWS_REGION="$REGION"
# export FLOW_COGNITO_STACK_NAME="$COGNITO_STACK"
# export FLOW_APIGATEWAY_STACK_NAME="$APIGATEWAY_STACK"

# # Run live tests
# if [[ "$VERBOSE" == "true" ]]; then
#     exec pipenv run behave "$TEST_PATH/features" --no-capture --no-capture-stderr --format=pretty
# else
#     exec pipenv run behave "$TEST_PATH/features" --format=pretty
# fi

echo 'INSIDE TEST LIVE WOOOO'

#!/bin/bash
set -e

# No parameters required for component tests
export TESTING_ENV='live'
pipenv run behave 