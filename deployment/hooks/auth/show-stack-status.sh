#!/bin/bash

# Colors for output
RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[1;33m'
BLUE=$'\033[0;34m'
NC=$'\033[0m' # No Color
BOLD=$'\033[1m'

# Configuration
ENV="${1}"
COLOR="${2}"
REGION="${3:-us-east-1}"

[[ -z "$ENV" ]] && { echo "Error: ENV required"; exit 1; }
[[ -z "$COLOR" ]] && { echo "Error: COLOR required"; exit 1; }

# Define all possible stacks (including blue/green variants)
STACKS=(
    "${ENV}-flow-frontend-cloudfront-traffic-routing"
    "${ENV}-flow-frontend-cloudfront-${COLOR}"
    "${ENV}-flow-frontend-s3-${COLOR}"
    "${ENV}-yertle-backend-api-traffic-routing"
    "${ENV}-yertle-backend-apigateway-${COLOR}"
    "${ENV}-yertle-backend-lambda-${COLOR}"
    "${ENV}-yertle-backend-postgresql-db-layer"
    "${ENV}-yertle-backend-cognito"
)

echo "${BOLD}========================================${NC}"
echo "${BOLD}Stack Status Report - Environment: ${YELLOW}${ENV}${NC}-${YELLOW}${COLOR}${NC}"
echo "${BOLD}========================================${NC}"
echo ""

# Function to get stack details
get_stack_details() {
    local stack_name=$1
    
    # Check if stack exists
    stack_info=$(aws cloudformation describe-stacks \
        --stack-name "$stack_name" \
        --region "$REGION" \
        2>/dev/null)
    
    if [ $? -eq 0 ]; then
        # Stack exists - extract details
        status=$(echo "$stack_info" | jq -r '.Stacks[0].StackStatus')
        last_updated=$(echo "$stack_info" | jq -r '.Stacks[0].LastUpdatedTime // .Stacks[0].CreationTime')
        
        # Format the timestamp
        if [ "$last_updated" != "null" ]; then
            last_updated=$(date -r $(date -j -f "%Y-%m-%dT%H:%M:%S" "${last_updated%%.*}" "+%s") "+%Y-%m-%d %H:%M:%S" 2>/dev/null || echo "$last_updated")
        fi
        
        # Get parameters
        parameters=$(echo "$stack_info" | jq -r '.Stacks[0].Parameters[] | "\(.ParameterKey)=\(.ParameterValue)"' 2>/dev/null | head -5)
        
        # Get outputs
        outputs=$(echo "$stack_info" | jq -r '.Stacks[0].Outputs[] | "\(.OutputKey)=\(.OutputValue)"' 2>/dev/null | head -5)
        
        # Determine color based on status
        if [[ "$status" == "CREATE_COMPLETE" ]] || [[ "$status" == "UPDATE_COMPLETE" ]]; then
            status_color="${GREEN}"
            status_icon="[OK]"
        elif [[ "$status" == *"IN_PROGRESS"* ]]; then
            status_color="${YELLOW}"
            status_icon="[IN PROGRESS]"
        elif [[ "$status" == *"FAILED"* ]] || [[ "$status" == *"ROLLBACK"* ]]; then
            status_color="${RED}"
            status_icon="[FAILED]"
        else
            status_color="${BLUE}"
            status_icon="[${status}]"
        fi
        
        # Display stack info
        echo "${BOLD}${stack_name}${NC}"
        echo "  ${status_color}${status_icon} Status: ${status}${NC}"
        echo "  Last Updated: ${last_updated}"
        
        if [ -n "$parameters" ]; then
            echo "  ${BLUE}Parameters:${NC}"
            echo "$parameters" | while IFS= read -r param; do
                echo "    - $param"
            done
        fi
        
        if [ -n "$outputs" ]; then
            echo "  ${BLUE}Outputs:${NC}"
            echo "$outputs" | while IFS= read -r output; do
                echo "    - $output"
            done
        fi
        
    else
        # Stack doesn't exist
        echo "${BOLD}${stack_name}${NC}"
        echo "  ${RED}[NOT DEPLOYED] Status: NOT DEPLOYED${NC}"
    fi
    
    echo "" # Empty line between stacks
}

# Check each stack
for stack in "${STACKS[@]}"; do
    get_stack_details "$stack"
done