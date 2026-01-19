#!/bin/bash
# =============================================================================
# LEARNING - Error pattern capture and learning system
# =============================================================================

LEARNINGS_FILE=""
KNOWN_ERRORS_FILE=""

# =============================================================================
# INITIALIZATION
# =============================================================================

init_learnings() {
    if [[ -z "$LEARNINGS_DIR" ]]; then
        LEARNINGS_DIR=".ralph/learnings"
    fi
    
    mkdir -p "$LEARNINGS_DIR"
    
    LEARNINGS_FILE="$LEARNINGS_DIR/error-fixes.jsonl"
    KNOWN_ERRORS_FILE="$LEARNINGS_DIR/known-errors.txt"
    
    # Create files if they don't exist
    touch "$LEARNINGS_FILE"
    touch "$KNOWN_ERRORS_FILE"
}

# =============================================================================
# LEARNING CAPTURE
# =============================================================================

capture_learning() {
    local task_id="$1"
    local error="$2"
    local fix="$3"
    
    if ! command -v jq &> /dev/null; then
        log_warn "jq not available - cannot capture learning"
        return 1
    fi
    
    # Normalize error for hashing
    local normalized_error
    normalized_error=$(normalize_error "$error")
    
    # Generate hash
    local error_hash
    error_hash=$(echo -n "$normalized_error" | md5sum | cut -d' ' -f1)
    
    # Check if already known
    if grep -q "^$error_hash$" "$KNOWN_ERRORS_FILE" 2>/dev/null; then
        log_debug "Error pattern already known, skipping"
        return 0
    fi
    
    # Add to known errors
    echo "$error_hash" >> "$KNOWN_ERRORS_FILE"
    
    # Create learning entry
    local timestamp
    timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    
    local entry
    entry=$(jq -nc \
        --arg task "$task_id" \
        --arg error "$error" \
        --arg fix "$fix" \
        --arg hash "$error_hash" \
        --arg ts "$timestamp" \
        '{task: $task, error: $error, fix: $fix, hash: $hash, timestamp: $ts}')
    
    echo "$entry" >> "$LEARNINGS_FILE"
    
    log_info "Captured new learning from task $task_id"
    log_progress "[LEARNING] Task $task_id: $fix"
    
    return 0
}

normalize_error() {
    local error="$1"
    
    # Remove file paths (they vary)
    error=$(echo "$error" | sed 's|/[^ ]*\.go||g')
    
    # Remove line numbers
    error=$(echo "$error" | sed 's/:[0-9]*:[0-9]*//g')
    
    # Remove timestamps
    error=$(echo "$error" | sed 's/[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}//g')
    
    # Normalize whitespace
    error=$(echo "$error" | tr -s '[:space:]' ' ' | sed 's/^ //;s/ $//')
    
    echo "$error"
}

# =============================================================================
# LEARNING RETRIEVAL
# =============================================================================

get_recent_learnings() {
    local count="${1:-10}"
    
    if [[ ! -f "$LEARNINGS_FILE" ]] || [[ ! -s "$LEARNINGS_FILE" ]]; then
        return
    fi
    
    if ! command -v jq &> /dev/null; then
        return
    fi
    
    # Get last N learnings and format
    tail -n "$count" "$LEARNINGS_FILE" | while read -r line; do
        local error fix
        error=$(echo "$line" | jq -r '.error' | head -c 200)
        fix=$(echo "$line" | jq -r '.fix')
        
        echo "- **Error**: $error..."
        echo "  **Fix**: $fix"
        echo ""
    done
}

# =============================================================================
# LEARNING COMMANDS
# =============================================================================

learning_stats() {
    init_learnings
    
    if [[ ! -f "$LEARNINGS_FILE" ]] || [[ ! -s "$LEARNINGS_FILE" ]]; then
        echo "No learnings captured yet."
        return
    fi
    
    local total unique
    total=$(wc -l < "$LEARNINGS_FILE")
    unique=$(wc -l < "$KNOWN_ERRORS_FILE")
    
    echo ""
    echo "Learning System Statistics"
    echo "=========================="
    echo ""
    echo "Total learnings: $total"
    echo "Unique patterns: $unique"
    echo ""
    
    if command -v jq &> /dev/null; then
        echo "Recent learnings:"
        echo ""
        tail -n 5 "$LEARNINGS_FILE" | while read -r line; do
            local task fix ts
            task=$(echo "$line" | jq -r '.task')
            fix=$(echo "$line" | jq -r '.fix')
            ts=$(echo "$line" | jq -r '.timestamp')
            echo "  [$ts] Task $task: $fix"
        done
    fi
    
    echo ""
}

learning_list() {
    init_learnings
    
    if [[ ! -f "$LEARNINGS_FILE" ]] || [[ ! -s "$LEARNINGS_FILE" ]]; then
        echo "No learnings captured yet."
        return
    fi
    
    if ! command -v jq &> /dev/null; then
        cat "$LEARNINGS_FILE"
        return
    fi
    
    echo ""
    echo "All Learnings"
    echo "============="
    echo ""
    
    local i=1
    while read -r line; do
        local task error fix
        task=$(echo "$line" | jq -r '.task')
        error=$(echo "$line" | jq -r '.error' | head -c 100)
        fix=$(echo "$line" | jq -r '.fix')
        
        echo "$i. Task $task"
        echo "   Error: $error..."
        echo "   Fix: $fix"
        echo ""
        ((i++))
    done < "$LEARNINGS_FILE"
}

learning_sync() {
    init_learnings
    
    local error_patterns="$PROMPTS_DIR/error-patterns.md"
    
    if [[ ! -f "$LEARNINGS_FILE" ]] || [[ ! -s "$LEARNINGS_FILE" ]]; then
        echo "No learnings to sync."
        return
    fi
    
    echo "Syncing learnings to $error_patterns..."
    
    # Append new learnings to error patterns
    {
        echo ""
        echo "## Learned Patterns"
        echo ""
        echo "These patterns were discovered during task execution:"
        echo ""
        
        tail -n 20 "$LEARNINGS_FILE" | while read -r line; do
            local fix
            fix=$(echo "$line" | jq -r '.fix' 2>/dev/null)
            if [[ -n "$fix" ]]; then
                echo "- $fix"
            fi
        done
    } >> "$error_patterns"
    
    echo "Done! Please review $error_patterns"
}

learning_cleanup() {
    local keep="${1:-50}"
    
    init_learnings
    
    local total
    total=$(wc -l < "$LEARNINGS_FILE")
    
    if [[ $total -le $keep ]]; then
        echo "Only $total learnings, nothing to clean up."
        return
    fi
    
    local remove=$((total - keep))
    
    echo "Removing $remove old learnings, keeping $keep..."
    
    local tmp
    tmp=$(mktemp)
    tail -n "$keep" "$LEARNINGS_FILE" > "$tmp"
    mv "$tmp" "$LEARNINGS_FILE"
    
    # Rebuild known errors from remaining learnings
    if command -v jq &> /dev/null; then
        jq -r '.hash' "$LEARNINGS_FILE" > "$KNOWN_ERRORS_FILE"
    fi
    
    echo "Done! Cleaned up $remove learnings."
}
