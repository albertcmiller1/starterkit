#!/bin/bash
# destroy.sh - Simple destroy script that deletes stacks in reverse order
set -e

# Source shared utilities
source "$(dirname "$0")/utils.sh"

# Parse command line arguments
show_help() {
    cat << EOF
    Usage: $0 [OPTIONS]

    Destroy components specified in configuration.yaml (in reverse order)

    OPTIONS:
        --dry-run    Show what would be destroyed without executing
        --yes, -y    Skip confirmation prompt (useful for automation)
        --help, -h   Show this help message

    EXAMPLES:
        $0                    # Destroy all active components
        $0 --dry-run          # Preview what would be destroyed
        $0 --yes              # Destroy without confirmation prompt

EOF
}

# Filter components to only include destroyable ones
filter_destroyable_components() {
    local all_components="$1"
    local filtered_components=()
    
    while IFS= read -r component; do
        [[ -z "$component" ]] && continue
        
        if is_hook "$component"; then
            # Check if hook should run on destroy
            local hook_path
            hook_path=$(get_hook_path "$component")
            
            local run_on
            run_on=$(yq eval "$hook_path.run_on" "$CONFIG_FILE")
            
            # Only include hooks that run on destroy
            if [[ "$run_on" == "destroy" ]] || [[ "$run_on" == "both" ]]; then
                filtered_components+=("$component")
            fi
        else
            # Always include non-hook components (stacks)
            filtered_components+=("$component")
        fi
    done <<< "$all_components"
    
    # Return filtered components
    printf '%s\n' "${filtered_components[@]}"
}

# Handle dry-run mode for destruction
handle_dry_run() {
    local filtered_components=("$@")
    
    log "DRY RUN - Showing stacks that would be destroyed:"
    echo ""
    
    local existing_stacks=()
    for component in "${filtered_components[@]}"; do
        [[ -z "$component" ]] && continue
        
        if is_hook "$component"; then
            # Determine if this is a global or environment-specific hook
            if [[ "$component" == hooks.* ]]; then
                # Global hook: hooks.hook_name
                local hook_name="${component#hooks.}"
                local hook_type_desc="global"
            else
                # Environment-specific hook: env.hooks.hook_name
                local env_name="${component%%.*}"  # Get environment (before first dot)
                local hook_name="${component##*.}"  # Get hook name (after last dot)
                local hook_type_desc="env: $env_name"
            fi
            
            echo "✓ $component (hook, $hook_type_desc) - would be executed during destruction"
        else
            # Get component configuration using dot notation path
            local component_path=".environments.$component"
            local stack_name=$(yq eval "$component_path.stack_name" "$CONFIG_FILE")
            local region=$(yq eval "$component_path.region" "$CONFIG_FILE")
            
            if [[ "$stack_name" != "null" && "$region" != "null" ]]; then
                # Check if stack exists
                if aws cloudformation describe-stacks \
                    --stack-name "$stack_name" \
                    --region "$region" >/dev/null 2>&1; then
                    existing_stacks+=("$component")
                    echo "✓ $component ($stack_name) - EXISTS, would be destroyed"
                else
                    echo "- $component ($stack_name) - does not exist, would be skipped"
                fi
            fi
        fi
    done
    
    if [[ ${#existing_stacks[@]} -eq 0 ]]; then
        log "No existing stacks found. Nothing would be destroyed."
    else
        log "Found ${#existing_stacks[@]} existing stacks that would be destroyed."
    fi
    
    log "DRY RUN complete. Use without --dry-run to execute destruction."
    exit 0
}

# Process hook for destruction
process_hook() {
    local component="$1"
    
    # Use shared logging function for hook execution
    log_hook_execution "$component"
    
    # Get hook path for execution
    local hook_path
    hook_path=$(get_hook_path "$component")
    
    # Get hook name
    local hook_name="${component##*.}"
    
    # Execute the hook (this will show parameters and handle run_on logic) - make hook failures non-fatal
    execute_hook "$hook_path" "$CONFIG_FILE" "$hook_name" "destroy" || true
    
    log "=============================================="
}

# Destroy a stack
destroy_stack() {
    local component="$1"
    
    # Get component configuration using dot notation path
    local component_path=".environments.$component"
    local stack_name=$(yq eval "$component_path.stack_name" "$CONFIG_FILE")
    local region=$(yq eval "$component_path.region" "$CONFIG_FILE")
    
    # Validate required fields
    [[ "$stack_name" == "null" ]] && error "Component $component missing stack_name"
    [[ "$region" == "null" ]] && error "Component $component missing region"
    
    # Check if stack exists
    if ! aws cloudformation describe-stacks \
        --stack-name "$stack_name" \
        --region "$region" >/dev/null 2>&1; then
        warn "Stack $stack_name does not exist, skipping"
        return 0
    fi
    
    # Delete stack
    log "Deleting stack: $stack_name"
    aws cloudformation delete-stack \
        --stack-name "$stack_name" \
        --region "$region"
    
    # Wait for deletion
    log "Waiting for stack deletion to complete..."
    aws cloudformation wait stack-delete-complete \
        --stack-name "$stack_name" \
        --region "$region" || warn "Stack deletion may have failed"
    
    log_success "✓ Component destroyed: $component"
    log "=============================================="
    echo ""
}

# Main execution
main() {
    # Parse arguments
    parse_common_args show_help "$@"
    
    # Check dependencies
    check_dependencies yq aws
    
    # Check configuration file exists
    [[ ! -f "$CONFIG_FILE" ]] && error "Configuration file not found: $CONFIG_FILE"
    
    log "Starting destruction..."
    
    # Get components in reverse order for destruction
    all_components=$(get_pipeline_components "$CONFIG_FILE" "true")
    
    # Filter to only include destroyable components
    filtered_components=$(filter_destroyable_components "$all_components")
    
    # Convert to array
    IFS=$'\n'
    local filtered_array=($filtered_components)
    IFS=' '
    
    log "Components to destroy (reverse order):"
    if [[ ${#filtered_array[@]} -eq 0 ]]; then
        echo "  (no components will be destroyed)"
    else
        for component in "${filtered_array[@]}"; do
            echo "  - $component"
        done
    fi
    
    # Confirmation prompt
    prompt_confirmation "destroy" "$SKIP_CONFIRMATION" "${#filtered_array[@]}"
    
    # Handle dry-run mode
    if [[ "$DRY_RUN" == "true" ]]; then
        handle_dry_run "${filtered_array[@]}"
    fi
    
    # Destroy each component
    for component in "${filtered_array[@]}"; do
        [[ -z "$component" ]] && continue
        
        # Use shared logging function for component header
        log_component_header "$component" "destroy"
        
        if is_hook "$component"; then
            process_hook "$component"
        else
            destroy_stack "$component"
        fi
    done
    
    log "All components destroyed successfully!"
}

# Run main function
main "$@"