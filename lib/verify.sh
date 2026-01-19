#!/bin/bash
# =============================================================================
# VERIFY - Verification execution and validation
# =============================================================================

# Globals from presets
# VERIFY_COMMANDS - Array of verification commands
# QUICK_VERIFY - Single quick verification command

# =============================================================================
# VERIFICATION EXECUTION
# =============================================================================

run_verification() {
    if [[ ${#VERIFY_COMMANDS[@]} -eq 0 ]]; then
        log_warn "No verification commands configured"
        return 0
    fi

    log_info "Running verification..."
    
    cd "$PROJECT_ROOT" || return 1
    
    local failed=false
    
    for cmd in "${VERIFY_COMMANDS[@]}"; do
        log_debug "Running: $cmd"
        
        if ! timeout "$VERIFY_TIMEOUT" bash -c "$cmd"; then
            log_error "Verification failed: $cmd"
            failed=true
            break
        fi
    done
    
    if $failed; then
        return 1
    else
        log_success "All verification passed"
        return 0
    fi
}

run_quick_verify() {
    if [[ -z "$QUICK_VERIFY" ]]; then
        # Fall back to full verification
        run_verification
        return $?
    fi

    log_info "Running quick verification..."
    
    cd "$PROJECT_ROOT" || return 1
    
    if timeout "$VERIFY_TIMEOUT" bash -c "$QUICK_VERIFY"; then
        log_success "Quick verification passed"
        return 0
    else
        log_error "Quick verification failed"
        return 1
    fi
}

# =============================================================================
# RESPONSE PARSING
# =============================================================================

parse_response_status() {
    local response="$1"
    
    if echo "$response" | grep -q "TASK_COMPLETED"; then
        echo "completed"
    elif echo "$response" | grep -q "TASK_BLOCKED"; then
        echo "blocked"
    elif echo "$response" | grep -q "TASK_FAILED"; then
        echo "failed"
    else
        echo "unclear"
    fi
}

extract_error_message() {
    local response="$1"
    
    # Extract error after TASK_BLOCKED: or TASK_FAILED:
    echo "$response" | grep -oP '(?<=TASK_(BLOCKED|FAILED):)[^\n]*' | head -1 | sed 's/^[[:space:]]*//'
}

extract_task_summary() {
    local response="$1"
    
    # Try to extract a summary from common patterns
    local summary=""
    
    # Look for "Files created:" section
    if echo "$response" | grep -q "Files created:"; then
        summary=$(echo "$response" | grep -A5 "Files created:" | head -5)
    # Look for summary marker
    elif echo "$response" | grep -q "Summary:"; then
        summary=$(echo "$response" | grep -oP '(?<=Summary:)[^\n]*' | head -1)
    # Look for changes made
    elif echo "$response" | grep -q "Changes made:"; then
        summary=$(echo "$response" | grep -A3 "Changes made:" | head -3)
    fi
    
    echo "$summary"
}

extract_learnings() {
    local response="$1"
    
    # Look for learning markers in response
    local learnings=""
    
    if echo "$response" | grep -q "\[LEARNING\]"; then
        learnings=$(echo "$response" | grep "\[LEARNING\]" | sed 's/.*\[LEARNING\]//')
    elif echo "$response" | grep -q "Learned:"; then
        learnings=$(echo "$response" | grep -oP '(?<=Learned:)[^\n]*')
    fi
    
    echo "$learnings"
}

extract_fix_description() {
    local response="$1"
    local error_context="$2"
    
    # Try to describe what was fixed
    local fix=""
    
    if echo "$response" | grep -q "Fixed:"; then
        fix=$(echo "$response" | grep -oP '(?<=Fixed:)[^\n]*' | head -1)
    elif echo "$response" | grep -q "Fix:"; then
        fix=$(echo "$response" | grep -oP '(?<=Fix:)[^\n]*' | head -1)
    else
        fix="Fixed error from previous verification"
    fi
    
    echo "$fix"
}
