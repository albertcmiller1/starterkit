#!/bin/bash
# utils.sh - Shared utilities for deployment scripts

# Colors for output (macOS compatible)
RED=$'\033[0;31m'
GREEN=$'\033[0;32m'
YELLOW=$'\033[1;33m'
BLUE=$'\033[0;34m'
NC=$'\033[0m' # No Color
BOLD=$'\033[1m'

# Enhanced logging functions with colors
log() { echo "[$(date '+%H:%M:%S')] $1"; }
log_success() { echo "${GREEN}[$(date '+%H:%M:%S')] ✓ SUCCESS: $1${NC}"; }
log_error() { echo "${RED}[$(date '+%H:%M:%S')] ✗ ERROR: $1${NC}" >&2; }
log_warn() { echo "${YELLOW}[$(date '+%H:%M:%S')] ⚠ WARN: $1${NC}"; }
warn() { echo "${YELLOW}[$(date '+%H:%M:%S')] ⚠ WARN: $1${NC}"; }
error() { echo "${RED}[ERROR] $1${NC}" >&2; exit 1; }

# Configuration file path
CONFIG_FILE="./deployment/configuration.yaml"

# Check dependencies
check_dependencies() {
    local deps=("$@")
    for dep in "${deps[@]}"; do
        command -v "$dep" >/dev/null || error "$dep is required."
    done
}

# Get hook path from component name
# Usage: hook_path=$(get_hook_path "component")
get_hook_path() {
    local component="$1"
    
    if [[ "$component" == hooks.* ]]; then
        # Global hook: hooks.hook_name
        local hook_name="${component#hooks.}"
        echo ".hooks.${hook_name}"
    else
        # Environment-specific hook: could be env.hooks.hook_name or env.color.hooks.hook_name
        if [[ "$component" =~ ^[^.]+\.(blue|green)\.hooks\. ]]; then
            # Blue/Green hook: env.color.hooks.hook_name
            local env_name="${component%%.*}"  # Get environment (before first dot)
            local remaining="${component#*.}"  # Remove env part
            local color="${remaining%%.*}"     # Get color (blue/green)
            local hook_name="${component##*.}" # Get hook name (after last dot)
            echo ".environments.${env_name}.${color}.hooks.${hook_name}"
        else
            # Direct environment hook: env.hooks.hook_name
            local env_name="${component%%.*}"  # Get environment (before first dot)
            local hook_name="${component##*.}"  # Get hook name (after last dot)
            echo ".environments.${env_name}.hooks.${hook_name}"
        fi
    fi
}

# Get pipeline components and build combined list
get_pipeline_components() {
    local config_file="$1"
    local reverse_order="${2:-false}"
    
    # Get active deployments
    local active_pipelines
    active_pipelines=$(yq eval '.deployments[]' "$config_file" 2>/dev/null || true)
    if [[ -z "$active_pipelines" ]]; then
        error "No pipelines specified in deployments section"
    fi

    # Build combined component list from active pipelines
    local components=""
    while IFS= read -r pipeline; do
        [[ -z "$pipeline" ]] && continue
        local pipeline_components
        pipeline_components=$(yq eval ".pipelines.$pipeline[]" "$config_file" 2>/dev/null || true)
        if [[ -n "$pipeline_components" ]]; then
            [[ -n "$components" ]] && components="$components"$'\n'
            components="$components$pipeline_components"
        fi
    done <<< "$active_pipelines"

    if [[ -z "$components" ]]; then
        error "No components found in specified pipelines"
    fi
    
    # Reverse for destruction if requested
    if [[ "$reverse_order" == "true" ]]; then
        components=$(echo "$components" | tail -r)
    fi
    
    echo "$components"
}

# Prompt for confirmation
prompt_confirmation() {
    local action="$1"  # "deploy" or "destroy"
    local skip_confirmation="$2"
    local component_count="$3"
    
    if [[ "$skip_confirmation" == "false" && "$component_count" -gt 0 ]]; then
        echo ""
        echo "  You are about to $action the components listed above."
        printf "Type '$action' to continue: "
        read -r confirmation
        if [[ "$(echo "$confirmation" | tr '[:upper:]' '[:lower:]')" != "$action" ]]; then
            local capitalized_action="$(echo "$action" | sed 's/^./\U&/')"
            log "${capitalized_action} cancelled."
            exit 0
        fi
        echo ""
    fi
}

# Execute hook script
execute_hook() {
    local hook_path="$1"
    local config_file="$2"
    local hook_name="$3"
    local action="$4"  # "deploy" or "destroy"
    
    # Get hook configuration
    local script
    local run_on
    script=$(yq eval "$hook_path.script" "$config_file")
    run_on=$(yq eval "$hook_path.run_on" "$config_file")
    
    # Check if hook should run for this action
    if [[ "$run_on" != "$action" && "$run_on" != "both" ]]; then
        log "Skipping hook $hook_name (run_on: $run_on)"
        return 0
    fi
    
    # Get hook parameters
    local params=""
    local param_keys
    param_keys=$(yq eval "$hook_path.parameters | keys[]" "$config_file" 2>/dev/null || true)
    if [[ -n "$param_keys" ]]; then
        while IFS= read -r param_key; do
            [[ -z "$param_key" ]] && continue
            local param_value
            param_value=$(yq eval "$hook_path.parameters.\"$param_key\"" "$config_file")
            params="$params \"$param_value\""
        done <<< "$param_keys"
    fi
    

    
    # Show hook parameters for debugging (deploy only)
    if [[ "$action" == "deploy" && -n "$params" ]]; then
        echo ""
        log "HOOK PARAMETERS FOR $hook_name:"
        log "=============================================="
        format_parameter_list "$params"
        log "=============================================="
        echo ""
    fi
    
    # Execute hook script
    if [[ -f "$script" ]]; then
        log "Running hook script: $script"
        if [[ -n "$params" ]]; then
            eval "param_array=($params)"
            if "$script" "${param_array[@]}"; then
                log_success "Hook completed: $hook_name"
                return 0
            else
                log_warn "Hook $hook_name failed (non-fatal)"
                return 1
            fi
        else
            if "$script"; then
                log_success "Hook completed: $hook_name"
                return 0
            else
                log_warn "Hook $hook_name failed (non-fatal)"
                return 1
            fi
        fi
    else
        warn "Hook script not found: $script"
        return 1
    fi
}

# Format parameter list for display
format_parameter_list() {
    local parameters="$1"
    
    if [[ -n "$parameters" ]]; then
        # Format parameters nicely for display without using pipes
        local formatted_params
        formatted_params=$(echo "$parameters" | tr ' ' '\n')
        while IFS= read -r param; do
            [[ -n "$param" ]] && echo "  $param"
        done <<< "$formatted_params"
    else
        echo "  No parameters"
    fi
}

# Check if component is a hook
is_hook() {
    local component="$1"
    [[ "$component" == hooks.* ]] || [[ "$component" == *.hooks.* ]]
}

# Log component processing header
log_component_header() {
    local component="$1"
    local action="$2"
    
    echo ""
    echo ""
    echo ""
    log "=============================================="
    log "Processing component: $component"
    log "=============================================="
    echo ""
}

# Log hook execution message with proper formatting
log_hook_execution() {
    local component="$1"
    
    # Determine if this is a global or environment-specific hook
    if [[ "$component" == hooks.* ]]; then
        # Global hook: hooks.hook_name
        local hook_name="${component#hooks.}"
        log "EXECUTING GLOBAL HOOK: $hook_name"
    else
        # Environment-specific hook: could be env.hooks.hook_name or env.color.hooks.hook_name
        if [[ "$component" =~ ^[^.]+\.(blue|green)\.hooks\. ]]; then
            # Blue/Green hook: env.color.hooks.hook_name
            local env_name="${component%%.*}"  # Get environment (before first dot)
            local remaining="${component#*.}"  # Remove env part
            local color="${remaining%%.*}"     # Get color (blue/green)
            local hook_name="${component##*.}" # Get hook name (after last dot)
            log "EXECUTING BLUE/GREEN HOOK: $hook_name (environment: $env_name, color: $color)"
        else
            # Direct environment hook: env.hooks.hook_name
            local env_name="${component%%.*}"  # Get environment (before first dot)
            local hook_name="${component##*.}"  # Get hook name (after last dot)
            log "EXECUTING ENVIRONMENT HOOK: $hook_name (environment: $env_name)"
        fi
    fi
    log "=============================================="
}

# Parse common command line arguments
# Usage: parse_common_args "$@"
# Sets global variables: DRY_RUN, SKIP_CONFIRMATION
parse_common_args() {
    DRY_RUN=false
    SKIP_CONFIRMATION=false
    local show_help_func="$1"
    shift
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --yes|-y)
                SKIP_CONFIRMATION=true
                shift
                ;;
            --help|-h)
                $show_help_func
                exit 0
                ;;
            *)
                error "Unknown option: $1. Use --help for usage information."
                ;;
        esac
    done
}