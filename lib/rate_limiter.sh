#!/bin/bash
# =============================================================================
# RATE LIMITER - Prevent API overuse
# =============================================================================

# Configuration
RATE_LIMIT_ENABLED="${RATE_LIMIT_ENABLED:-true}"
CALLS_PER_HOUR=100
SLEEP_BETWEEN_TASKS=5  # seconds

# State file
RATE_LIMIT_FILE=""
CALL_TIMESTAMPS=()

# =============================================================================
# INITIALIZATION
# =============================================================================

rate_limiter_init() {
    if [[ -z "$RALPH_DIR" ]]; then
        return
    fi
    
    RATE_LIMIT_FILE="$RALPH_DIR/.rate_limit"
    
    # Load existing timestamps
    if [[ -f "$RATE_LIMIT_FILE" ]]; then
        mapfile -t CALL_TIMESTAMPS < "$RATE_LIMIT_FILE"
    fi
    
    # Prune old timestamps (older than 1 hour)
    rate_limiter_prune
}

# =============================================================================
# RATE LIMITING
# =============================================================================

rate_limiter_check() {
    if [[ "$RATE_LIMIT_ENABLED" != "true" ]]; then
        return 0
    fi
    
    rate_limiter_prune
    
    local count=${#CALL_TIMESTAMPS[@]}
    
    if [[ $count -ge $CALLS_PER_HOUR ]]; then
        local oldest=${CALL_TIMESTAMPS[0]}
        local wait_until=$((oldest + 3600))
        local now
        now=$(date +%s)
        local wait_time=$((wait_until - now))
        
        if [[ $wait_time -gt 0 ]]; then
            log_warn "Rate limit reached ($CALLS_PER_HOUR calls/hour)"
            log_info "Waiting ${wait_time}s until $(date -d "@$wait_until" '+%H:%M:%S')"
            
            # Offer options
            echo -e "${YELLOW}Options: [w] wait, [q] quit${NC}"
            read -t 10 -r response || response="w"
            
            case "$response" in
                q) exit 0 ;;
                *)
                    log_info "Waiting..."
                    sleep "$wait_time"
                    ;;
            esac
        fi
    fi
    
    return 0
}

rate_limiter_record() {
    if [[ "$RATE_LIMIT_ENABLED" != "true" ]]; then
        return
    fi
    
    local now
    now=$(date +%s)
    CALL_TIMESTAMPS+=("$now")
    
    # Save to file
    if [[ -n "$RATE_LIMIT_FILE" ]]; then
        printf '%s\n' "${CALL_TIMESTAMPS[@]}" > "$RATE_LIMIT_FILE"
    fi
}

rate_limiter_prune() {
    local now
    now=$(date +%s)
    local one_hour_ago=$((now - 3600))
    
    local new_timestamps=()
    for ts in "${CALL_TIMESTAMPS[@]}"; do
        if [[ $ts -gt $one_hour_ago ]]; then
            new_timestamps+=("$ts")
        fi
    done
    CALL_TIMESTAMPS=("${new_timestamps[@]}")
    
    # Update file
    if [[ -n "$RATE_LIMIT_FILE" ]]; then
        printf '%s\n' "${CALL_TIMESTAMPS[@]}" > "$RATE_LIMIT_FILE"
    fi
}

rate_limiter_sleep_between() {
    if [[ "$RATE_LIMIT_ENABLED" == "true" && $SLEEP_BETWEEN_TASKS -gt 0 ]]; then
        log_debug "Sleeping ${SLEEP_BETWEEN_TASKS}s between tasks..."
        sleep "$SLEEP_BETWEEN_TASKS"
    fi
}

# =============================================================================
# STATUS
# =============================================================================

rate_limiter_status() {
    rate_limiter_prune
    local count=${#CALL_TIMESTAMPS[@]}
    local remaining=$((CALLS_PER_HOUR - count))
    
    echo "Rate Limiter Status:"
    echo "  Enabled: $RATE_LIMIT_ENABLED"
    echo "  Calls this hour: $count / $CALLS_PER_HOUR"
    echo "  Remaining: $remaining"
    
    if [[ $count -gt 0 ]]; then
        local oldest=${CALL_TIMESTAMPS[0]}
        local reset_at=$((oldest + 3600))
        echo "  Resets at: $(date -d "@$reset_at" '+%H:%M:%S')"
    fi
}
