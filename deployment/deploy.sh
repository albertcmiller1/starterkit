#!/bin/bash
# deploy.sh - Simple deployment script that reads configuration.yaml and deploys components
set -e

# Source shared utilities
source "$(dirname "$0")/utils.sh"

# Parse command line arguments
show_help() {
    cat << EOF
    Usage: $0 [OPTIONS]

    Deploy components specified in configuration.yaml

    OPTIONS:
        --dry-run    Show what would be deployed without executing
        --yes, -y    Skip confirmation prompt (useful for automation)
        --help, -h   Show this help message

    EXAMPLES:
        $0                    # Deploy all active components
        $0 --dry-run          # Preview what would be deployed
        $0 --yes              # Deploy without confirmation prompt
        DEBUG=true $0         # Enable debug logging

EOF
}

# Component-specific warnings
show_component_warnings() {
    local component="$1"
    case "$component" in
        *.frontend.cloudfront)
            warn "CloudFront deployment can take 15-45 minutes to complete"
            ;;
    esac
}

# Component-specific output validation
validate_component_outputs() {
    local component="$1"
    local stack_name="$2"
    local region="$3"
    
    case "$component" in
        *.backend.cognito)
            local user_pool_arn
            user_pool_arn=$(aws cloudformation describe-stacks \
                --stack-name "$stack_name" \
                --region "$region" \
                --query 'Stacks[0].Outputs[?OutputKey==`UserPoolArn`].OutputValue' \
                --output text 2>/dev/null || echo "")
            [[ -z "$user_pool_arn" ]] && warn "UserPoolArn output not found for $stack_name"
            ;;
        *.frontend.cloudfront)
            local distribution_id
            distribution_id=$(aws cloudformation describe-stacks \
                --stack-name "$stack_name" \
                --region "$region" \
                --query 'Stacks[0].Outputs[?OutputKey==`DistributionId`].OutputValue' \
                --output text 2>/dev/null || echo "")
            [[ -z "$distribution_id" ]] && warn "DistributionId output not found for $stack_name"
            ;;
    esac
    
    return 0
}

# Resolve dynamic parameters by executing AWS CLI commands
resolve_dynamic_params() {
    local component="$1"
    local resolved_params=""
    
    log "resolve_dynamic_params: Processing component $component" >&2
    
    # Check if component has dynamic_params section
    local component_path=".environments.$component"
    local dynamic_param_keys
    dynamic_param_keys=$(yq eval "$component_path.dynamic_params | keys[]" "$CONFIG_FILE" 2>/dev/null || true)
    
    if [[ -n "$dynamic_param_keys" ]]; then
        while IFS= read -r param_key; do
            [[ -z "$param_key" ]] && continue
            
            # Get the command and dependency for this dynamic parameter
            local param_command param_dependency
            param_command=$(yq eval "$component_path.dynamic_params.\"$param_key\".command" "$CONFIG_FILE")
            param_dependency=$(yq eval "$component_path.dynamic_params.\"$param_key\".depends_on" "$CONFIG_FILE")
            
            if [[ "$param_command" != "null" && "$param_dependency" != "null" ]]; then
                # Always execute the command - it has its own fallback logic
                local resolved_value
                resolved_value=$(eval "$param_command" 2>/dev/null)
                
                # If the value is empty or None, check if we need a fallback
                if [[ -z "$resolved_value" || "$resolved_value" == "None" ]]; then
                    # For green endpoints that don't exist, use placeholders
                    if [[ "$param_key" == "GreenApiEndpoint" ]]; then
                        resolved_value="placeholder.execute-api.us-east-1.amazonaws.com"
                        log "Using placeholder for $param_key = $resolved_value" >&2
                    elif [[ "$param_key" == "GreenCloudFrontEndpoint" ]]; then
                        resolved_value="placeholder.cloudfront.net"
                        log "Using placeholder for $param_key = $resolved_value" >&2
                    else
                        echo "WARN: Could not resolve dynamic parameter $param_key" >&2
                    fi
                fi
                
                if [[ -n "$resolved_value" && "$resolved_value" != "None" ]]; then
                    resolved_params="$resolved_params $param_key=\"$resolved_value\""
                    log "Resolved $param_key = $resolved_value" >&2
                else
                    echo "WARN: Could not resolve dynamic parameter $param_key using command: $param_command" >&2
                fi
            else
                echo "WARN: Invalid dynamic parameter configuration for $param_key" >&2
            fi
        done <<< "$dynamic_param_keys"
    fi
    
    echo "$resolved_params"
}

# Build parameters (static + dynamic)
build_parameters() {
    local component="$1"
    local component_path=".environments.$component"
    local parameters=""
    
    # Add static parameters
    local param_keys
    param_keys=$(yq eval "$component_path.parameters | keys[]" "$CONFIG_FILE" 2>/dev/null || true)
    if [[ -n "$param_keys" ]]; then
        while IFS= read -r param_key; do
            [[ -z "$param_key" ]] && continue
            local param_value
            param_value=$(yq eval "$component_path.parameters.\"$param_key\"" "$CONFIG_FILE")
            parameters="$parameters $param_key=\"$param_value\""
        done <<< "$param_keys"
    fi
    
    # Add dynamic parameters
    log "Resolving dynamic parameters for $component..." >&2
    local dynamic_parameters
    dynamic_parameters=$(resolve_dynamic_params "$component")
    if [[ -n "$dynamic_parameters" ]]; then
        log "Dynamic parameters resolved: $dynamic_parameters" >&2
        parameters="$parameters$dynamic_parameters"
    else
        log "No dynamic parameters found for $component" >&2
    fi
    
    echo "$parameters"
}

# Handle SAM build if required
handle_sam_build() {
    local component="$1"
    local template_path="$2"
    local build_required="$3"
    
    if [[ "$build_required" != "true" ]]; then
        return 0
    fi
    
    local template_dir
    template_dir=$(dirname "$template_path")
    local build_marker="$template_dir/.aws-sam/build/.build-timestamp"
    
    # Determine if we need to build
    local need_build=false
    
    if [[ ! -f "$build_marker" ]]; then
        log "No previous build found for $component"
        need_build=true
    elif [[ "$template_path" -nt "$build_marker" ]]; then
        log "Template changed since last build for $component"
        need_build=true
    elif [[ -n $(find "$template_dir" -name "*.py" -newer "$build_marker" 2>/dev/null) ]]; then
        log "Source code changed since last build for $component"
        need_build=true
    else
        log "Skipping build for $component (no changes detected)"
    fi
    
    if [[ "$need_build" == "true" ]]; then
        log "Running SAM build for $component..."
        
        # Change to template directory for build
        local original_dir
        original_dir=$(pwd)
        cd "$template_dir"
        
        if ! sam build --template-file "$(basename "$template_path")"; then
            cd "$original_dir"
            log_error "SAM build failed for $component"
            exit 1
        fi
        
        # Touch marker file after successful build
        mkdir -p "$(dirname "$build_marker")"
        touch "$build_marker"
        
        cd "$original_dir"
    fi
}

# Deploy stack with SAM
deploy_stack() {
    local stack_name="$1"
    local template_path="$2"
    local parameters="$3"
    local region="$4"
    local component="$5"
    
    log "Deploying stack: $stack_name"
    if ! sam deploy \
        --stack-name "$stack_name" \
        --template-file "$template_path" \
        --parameter-overrides $parameters \
        --region "$region" \
        --capabilities CAPABILITY_IAM \
        --no-confirm-changeset \
        --resolve-s3; then
        
        # Handle "no changes" case
        if sam list stack-outputs --stack-name "$stack_name" --region "$region" >/dev/null 2>&1; then
            log "No changes needed for $stack_name (already up-to-date)"
            validate_component_outputs "$component" "$stack_name" "$region" || true
            log_success "Component deployed successfully: $component"
            return 0
        else
            log_error "Deployment failed for $component"
            exit 1
        fi
    fi
    
    # Wait for stack to be ready (especially important for CloudFront)
    case "$component" in
        *-cloudfront|*-frontend-cloudfront)
            log "Waiting for CloudFront deployment to complete (this may take a while)..."
            ;;
    esac
    
    log_success "Stack operation completed successfully"
    validate_component_outputs "$component" "$stack_name" "$region"
    log_success "Component deployed successfully: $component"
}

# Handle dry-run mode
handle_dry_run() {
    local components="$1"
    
    log "DRY RUN - Showing component details:"
    echo ""
    
    while IFS= read -r component; do
        [[ -z "$component" ]] && continue
        
        if is_hook "$component"; then
            echo "Hook: $component"
            
            # Determine if this is a global or environment-specific hook
            if [[ "$component" == hooks.* ]]; then
                # Global hook: hooks.hook_name
                local hook_name="${component#hooks.}"
                local hook_path=".hooks.${hook_name}"
                echo "  Type: Global Hook"
                echo "  Hook Name: $hook_name"
            else
                # Environment-specific hook: could be env.hooks.hook_name or env.color.hooks.hook_name
                if [[ "$component" =~ ^[^.]+\.(blue|green)\.hooks\. ]]; then
                    # Blue/Green hook: env.color.hooks.hook_name
                    local env_name="${component%%.*}"  # Get environment (before first dot)
                    local remaining="${component#*.}"  # Remove env part
                    local color="${remaining%%.*}"     # Get color (blue/green)
                    local hook_name="${component##*.}" # Get hook name (after last dot)
                    local hook_path=".environments.${env_name}.${color}.hooks.${hook_name}"
                    echo "  Type: Blue/Green Hook"
                    echo "  Environment: $env_name"
                    echo "  Color: $color"
                    echo "  Hook Name: $hook_name"
                else
                    # Direct environment hook: env.hooks.hook_name
                    local env_name="${component%%.*}"  # Get environment (before first dot)
                    local hook_name="${component##*.}"  # Get hook name (after last dot)
                    local hook_path=".environments.${env_name}.hooks.${hook_name}"
                    echo "  Type: Environment-Specific Hook"
                    echo "  Environment: $env_name"
                    echo "  Hook Name: $hook_name"
                fi
            fi
            
            local script run_on
            script=$(yq eval "$hook_path.script" "$CONFIG_FILE")
            run_on=$(yq eval "$hook_path.run_on" "$CONFIG_FILE")
            
            echo "  Script: $script"
            echo "  Run On: $run_on"
            echo "  Would Execute: $(if [[ "$run_on" == "deploy" ]] || [[ "$run_on" == "both" ]]; then echo "Yes"; else echo "No (run_on: $run_on)"; fi)"
        else
            echo "Component: $component"
            
            # Get component configuration using dot notation path
            local component_path=".environments.$component"
            local stack_name=$(yq eval "$component_path.stack_name" "$CONFIG_FILE")
            local template_file=$(yq eval "$component_path.template_file" "$CONFIG_FILE")
            local region=$(yq eval "$component_path.region" "$CONFIG_FILE")
            local build_required=$(yq eval "$component_path.build_required" "$CONFIG_FILE")
            
            echo "  Stack Name: $stack_name"
            echo "  Template: $template_file"
            echo "  Region: $region"
            echo "  Build Required: ${build_required:-false}"
            
            # Show dependencies if any
            local depends_on
            depends_on=$(yq eval ".environments.$component.depends_on" "$CONFIG_FILE" 2>/dev/null || echo "null")
            if [[ "$depends_on" != "null" ]]; then
                echo "  Dependencies: $depends_on"
            fi
        fi
        
        echo ""
    done <<< "$components"
    
    log "DRY RUN complete. Use without --dry-run to execute deployment."
    exit 0
}

# Process hook component
process_hook() {
    local component="$1"
    
    # Use shared logging function for hook execution
    log_hook_execution "$component"
    
    # Get hook path for execution
    local hook_path
    hook_path=$(get_hook_path "$component")
    
    # Get hook name
    local hook_name="${component##*.}"
    
    # Execute the hook (this will show parameters) - make hook failures non-fatal
    execute_hook "$hook_path" "$CONFIG_FILE" "$hook_name" "deploy" || true
    
    log "=============================================="
}

# Process stack component
process_stack() {
    local component="$1"
    
    # Show component-specific warnings
    show_component_warnings "$component"
    
    # Get component configuration using dot notation path
    local component_path=".environments.$component"
    local stack_name=$(yq eval "$component_path.stack_name" "$CONFIG_FILE")
    local template_file=$(yq eval "$component_path.template_file" "$CONFIG_FILE")
    local region=$(yq eval "$component_path.region" "$CONFIG_FILE")
    local build_required=$(yq eval "$component_path.build_required" "$CONFIG_FILE")
    
    # Validate required fields
    [[ "$stack_name" == "null" ]] && error "Component $component missing stack_name"
    [[ "$template_file" == "null" ]] && error "Component $component missing template_file"
    [[ "$region" == "null" ]] && error "Component $component missing region"
    
    # Check template exists
    local full_template_path="./$template_file"
    if [[ ! -f "$full_template_path" ]]; then
        full_template_path="$template_file"
        [[ ! -f "$full_template_path" ]] && error "Template not found: $template_file"
    fi
    
    # Build parameters
    local parameters
    parameters=$(build_parameters "$component")
    
    # Show parameters for debugging
    echo ""
    log "PARAMETERS FOR $component:"
    log "=============================================="
    format_parameter_list "$parameters"
    log "=============================================="
    echo ""
    
    # Handle SAM build if required
    handle_sam_build "$component" "$full_template_path" "$build_required"
    
    # Deploy the stack
    deploy_stack "$stack_name" "$full_template_path" "$parameters" "$region" "$component"
    
    log "=============================================="
    echo ""
}

# Main execution
main() {
    # Parse arguments
    parse_common_args show_help "$@"
    
    # Check dependencies
    check_dependencies yq sam aws npm docker
    
    # Check configuration file exists
    [[ ! -f "$CONFIG_FILE" ]] && error "Configuration file not found: $CONFIG_FILE"
    
    log "Starting deployment..."
    
    # Get components to deploy
    components=$(get_pipeline_components "$CONFIG_FILE" "false")
    
    log "Components to deploy:"
    echo "$components" | sed 's/^/  - /'
    
    # Confirmation prompt
    local component_count
    component_count=$(echo "$components" | wc -l | tr -d ' ')
    prompt_confirmation "deploy" "$SKIP_CONFIRMATION" "$component_count"
    
    # Handle dry-run mode
    if [[ "$DRY_RUN" == "true" ]]; then
        handle_dry_run "$components"
    fi
    
    # Deploy each component
    IFS=$'\n'
    local components_array=($components)
    IFS=' '
    
    for component in "${components_array[@]}"; do
        [[ -z "$component" ]] && continue
        
        # Use shared logging function for component header
        log_component_header "$component" "deploy"
        
        if is_hook "$component"; then
            process_hook "$component"
        else
            process_stack "$component"
        fi
    done
    
    log_success "All components deployed successfully!"
}

# Run main function
main "$@"