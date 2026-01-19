#!/bin/bash
# =============================================================================
# CIRCUIT BREAKER - Prevent stuck loops and runaway execution
# =============================================================================

# Configuration
CIRCUIT_BREAKER_ENABLED="${CIRCUIT_BREAKER_ENABLED:-true}"
MAX_CONSECUTIVE_FAILURES=3
MAX_SAME_ERROR_COUNT=3
NO_PROGRESS_THRESHOLD=5

# State
CONSECUTIVE_FAILURES=0
LAST_ERROR_HASH=""
SAME_ERROR_COUNT=0
LOOPS_WITHOUT_PROGRESS=0
LAST_TASK_COUNT=0

# =============================================================================
# CIRCUIT BREAKER CHECKS
# =============================================================================

circuit_breaker_init() {
    CONSECUTIVE_FAILURES=0
    LAST_ERROR_HASH=""
    SAME_ERROR_COUNT=0
    LOOPS_WITHOUT_PROGRESS=0
    
    if [[ -f "$TASKS_FILE" ]]; then
        LAST_TASK_COUNT=$(count_completed_tasks)
    fi
}

circuit_breaker_check() {
    if [[ "$CIRCUIT_BREAKER_ENABLED" != "true" ]]; then
        return 0  # Circuit breaker disabled
    fi
    
    # Check consecutive failures
    if [[ $CONSECUTIVE_FAILURES -ge $MAX_CONSECUTIVE_FAILURES ]]; then
        log_error "Circuit breaker triggered: $CONSECUTIVE_FAILURES consecutive failures"
        return 1
    fi
    
    # Check same error loop
    if [[ $SAME_ERROR_COUNT -ge $MAX_SAME_ERROR_COUNT ]]; then
        log_error "Circuit breaker triggered: Same error $SAME_ERROR_COUNT times"
        return 1
    fi
    
    # Check no progress
    if [[ $LOOPS_WITHOUT_PROGRESS -ge $NO_PROGRESS_THRESHOLD ]]; then
        log_error "Circuit breaker triggered: No progress for $LOOPS_WITHOUT_PROGRESS loops"
        return 1
    fi
    
    return 0
}

# =============================================================================
# STATE UPDATES
# =============================================================================

circuit_breaker_on_success() {
    CONSECUTIVE_FAILURES=0
    SAME_ERROR_COUNT=0
    LAST_ERROR_HASH=""
    
    # Check progress
    local current_count
    current_count=$(count_completed_tasks)
    if [[ $current_count -gt $LAST_TASK_COUNT ]]; then
        LOOPS_WITHOUT_PROGRESS=0
        LAST_TASK_COUNT=$current_count
    fi
}

circuit_breaker_on_failure() {
    local error_message="${1:-}"
    
    ((CONSECUTIVE_FAILURES++))
    ((LOOPS_WITHOUT_PROGRESS++))
    
    # Check if same error
    if [[ -n "$error_message" ]]; then
        local error_hash
        error_hash=$(echo -n "$error_message" | head -c 200 | md5sum | cut -d' ' -f1)
        
        if [[ "$error_hash" == "$LAST_ERROR_HASH" ]]; then
            ((SAME_ERROR_COUNT++))
        else
            SAME_ERROR_COUNT=1
            LAST_ERROR_HASH="$error_hash"
        fi
    fi
}

# =============================================================================
# HELPERS
# =============================================================================

count_completed_tasks() {
    if [[ -f "$TASKS_FILE" ]]; then
        jq '[.phases[].categories[].tasks[] | select(.status == "completed")] | length' "$TASKS_FILE" 2>/dev/null || echo 0
    else
        echo 0
    fi
}

circuit_breaker_status() {
    echo "Circuit Breaker Status:"
    echo "  Enabled: $CIRCUIT_BREAKER_ENABLED"
    echo "  Consecutive failures: $CONSECUTIVE_FAILURES / $MAX_CONSECUTIVE_FAILURES"
    echo "  Same error count: $SAME_ERROR_COUNT / $MAX_SAME_ERROR_COUNT"
    echo "  Loops without progress: $LOOPS_WITHOUT_PROGRESS / $NO_PROGRESS_THRESHOLD"
}
