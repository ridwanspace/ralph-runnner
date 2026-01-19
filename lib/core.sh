#!/bin/bash
# =============================================================================
# CORE - Shared utilities and configuration loading
# =============================================================================

# Globals set by load_config
RALPH_DIR=""
PROJECT_ROOT=""
CONFIG_FILE=""
TASKS_FILE=""
PROMPTS_DIR=""
LEARNINGS_DIR=""
LOGS_DIR=""

# Config values (defaults)
PROJECT_NAME=""
PROJECT_LANG="custom"
AI_BACKEND="claude"
AI_FLAGS="-p --dangerously-skip-permissions"
VERIFY_PRESET="custom"
VERIFY_COMMANDS=()
VERIFY_MAX_RETRIES=3
VERIFY_TIMEOUT=300
PHASES_ENABLED=true
PLANS_DIR=""
LEARNING_ENABLED=true
LEARNING_INJECT_LAST=10
COMMIT_ENABLED=true
COMMIT_AFTER_TASK=true
COMMIT_MESSAGE_TEMPLATE="feat({phase}): complete task {task_id} - {task_title}"
ON_FAILURE="pause"
MAX_RETRIES=2
OUTPUT_TERMINAL=true
OUTPUT_LOG_FILE=true

# Claude command
CLAUDE_CMD="claude"

# =============================================================================
# CONFIGURATION
# =============================================================================

load_config() {
    # Find .ralph directory
    if [[ -d ".ralph" ]]; then
        RALPH_DIR="$(pwd)/.ralph"
        PROJECT_ROOT="$(pwd)"
    elif [[ -d "../.ralph" ]]; then
        RALPH_DIR="$(cd .. && pwd)/.ralph"
        PROJECT_ROOT="$(cd .. && pwd)"
    else
        log_error "Not in a Ralph project. Run 'ralph init' first."
        exit 1
    fi

    CONFIG_FILE="$RALPH_DIR/ralph.yaml"
    
    if [[ ! -f "$CONFIG_FILE" ]]; then
        log_error "Config file not found: $CONFIG_FILE"
        exit 1
    fi

    # Parse YAML config (simple key: value parsing)
    parse_yaml_config "$CONFIG_FILE"

    # Set derived paths
    TASKS_FILE="${TASKS_FILE:-$RALPH_DIR/tasks.json}"
    PROMPTS_DIR="$RALPH_DIR/prompts"
    LEARNINGS_DIR="$RALPH_DIR/learnings"
    LOGS_DIR="$RALPH_DIR/logs"
    PLANS_DIR="${PLANS_DIR:-$PROJECT_ROOT/plans}"

    # Load verification preset
    load_verify_preset "$VERIFY_PRESET"

    # Create directories if needed
    mkdir -p "$LOGS_DIR" "$LEARNINGS_DIR"
}

parse_yaml_config() {
    local config_file="$1"
    
    # Simple YAML parsing - extract key values
    while IFS=': ' read -r key value; do
        # Skip comments and empty lines
        [[ -z "$key" || "$key" =~ ^# ]] && continue
        
        # Remove leading/trailing whitespace and quotes
        key=$(echo "$key" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        value=$(echo "$value" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/^"//;s/"$//')
        
        case "$key" in
            name) PROJECT_NAME="$value" ;;
            language) PROJECT_LANG="$value" ;;
            backend) AI_BACKEND="$value" ;;
            flags) AI_FLAGS="$value" ;;
            preset) VERIFY_PRESET="$value" ;;
            max_retries) VERIFY_MAX_RETRIES="$value" ;;
            timeout) VERIFY_TIMEOUT="$value" ;;
            enabled) 
                # Context-dependent - last one wins (usually learning.enabled)
                LEARNING_ENABLED="$value"
                ;;
            inject_last) LEARNING_INJECT_LAST="$value" ;;
            after_task) COMMIT_AFTER_TASK="$value" ;;
            mode) ON_FAILURE="$value" ;;
            file) TASKS_FILE="$value" ;;
            plans_dir) PLANS_DIR="$value" ;;
        esac
    done < "$config_file"

    # Resolve relative paths
    if [[ "$TASKS_FILE" == .* ]]; then
        TASKS_FILE="$PROJECT_ROOT/${TASKS_FILE#./}"
    fi
    if [[ -n "$PLANS_DIR" && "$PLANS_DIR" == .* ]]; then
        PLANS_DIR="$PROJECT_ROOT/${PLANS_DIR#./}"
    fi
}

load_verify_preset() {
    local preset="$1"
    local preset_file="$SCRIPT_DIR/presets/${preset}.sh"
    
    if [[ -f "$preset_file" ]]; then
        source "$preset_file"
    else
        # Default to build-only for custom
        VERIFY_COMMANDS=()
        QUICK_VERIFY=""
    fi
}

# =============================================================================
# TASK ID COMPARISON
# =============================================================================

# Compare task IDs (e.g., "1.1" vs "2.3")
# Returns: 0 if equal, 1 if first > second, 2 if first < second
compare_task_ids() {
    local id1="$1"
    local id2="$2"

    local cat1 num1 cat2 num2
    cat1=$(echo "$id1" | cut -d. -f1)
    num1=$(echo "$id1" | cut -d. -f2)
    cat2=$(echo "$id2" | cut -d. -f1)
    num2=$(echo "$id2" | cut -d. -f2)

    if [[ $cat1 -lt $cat2 ]]; then
        echo 2
    elif [[ $cat1 -gt $cat2 ]]; then
        echo 1
    elif [[ $num1 -lt $num2 ]]; then
        echo 2
    elif [[ $num1 -gt $num2 ]]; then
        echo 1
    else
        echo 0
    fi
}

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

# Check if command exists
require_command() {
    local cmd="$1"
    if ! command -v "$cmd" &> /dev/null; then
        log_error "Required command not found: $cmd"
        exit 1
    fi
}

# Create backup of file
backup_file() {
    local file="$1"
    if [[ -f "$file" ]]; then
        cp "$file" "${file}.bak"
    fi
}

# JSON helpers (requires jq)
json_get() {
    local file="$1"
    local query="$2"
    jq -r "$query" "$file"
}

json_set() {
    local file="$1"
    local query="$2"
    local value="$3"
    local tmp
    tmp=$(mktemp)
    jq "$query = $value" "$file" > "$tmp" && mv "$tmp" "$file"
}
