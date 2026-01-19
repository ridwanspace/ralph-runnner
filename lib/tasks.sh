#!/bin/bash
# =============================================================================
# TASKS - Task management and JSON operations
# =============================================================================

# =============================================================================
# TASK QUERIES
# =============================================================================

get_phase_data() {
    local phase="$1"
    jq -r ".phases[] | select(.id == \"$phase\")" "$TASKS_FILE"
}

get_task() {
    local phase="$1"
    local task_id="$2"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\")" "$TASKS_FILE"
}

get_task_title() {
    local phase="$1"
    local task_id="$2"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\") | .title" "$TASKS_FILE"
}

get_task_status() {
    local phase="$1"
    local task_id="$2"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\") | .status" "$TASKS_FILE"
}

get_task_description() {
    local phase="$1"
    local task_id="$2"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\") | .description" "$TASKS_FILE"
}

get_task_category() {
    local phase="$1"
    local task_id="$2"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[] | select(.tasks[].id == \"$task_id\") | .name" "$TASKS_FILE"
}

get_task_dependencies() {
    local phase="$1"
    local task_id="$2"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\") | .depends_on // [] | .[]" "$TASKS_FILE"
}

# =============================================================================
# TASK LISTS
# =============================================================================

get_all_task_ids() {
    local phase="$1"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[].tasks[].id" "$TASKS_FILE"
}

get_pending_task_ids() {
    local phase="$1"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.status == \"pending\") | .id" "$TASKS_FILE"
}

get_tasks_by_category() {
    local phase="$1"
    local category_id="$2"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[$((category_id - 1))].tasks[].id" "$TASKS_FILE"
}

get_tasks_in_range() {
    local phase="$1"
    local from_id="$2"
    local to_id="$3"

    local all_ids
    all_ids=$(get_all_task_ids "$phase")
    local result=""

    for id in $all_ids; do
        local include=true

        # Check from bound
        if [[ -n "$from_id" ]]; then
            local cmp
            cmp=$(compare_task_ids "$id" "$from_id")
            if [[ $cmp -eq 2 ]]; then
                include=false
            fi
        fi

        # Check to bound
        if [[ -n "$to_id" ]] && $include; then
            local cmp
            cmp=$(compare_task_ids "$id" "$to_id")
            if [[ $cmp -eq 1 ]]; then
                include=false
            fi
        fi

        if $include; then
            result="$result $id"
        fi
    done

    echo "$result"
}

# =============================================================================
# TASK MUTATIONS
# =============================================================================

set_task_status() {
    local phase="$1"
    local task_id="$2"
    local status="$3"
    
    local tmp
    tmp=$(mktemp)
    
    jq "(.phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\")).status = \"$status\"" "$TASKS_FILE" > "$tmp" && mv "$tmp" "$TASKS_FILE"
}

set_task_error() {
    local phase="$1"
    local task_id="$2"
    local error="$3"
    
    local tmp
    tmp=$(mktemp)
    
    jq "(.phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\")).error = \"$error\"" "$TASKS_FILE" > "$tmp" && mv "$tmp" "$TASKS_FILE"
}

increment_retry_count() {
    local phase="$1"
    local task_id="$2"
    
    local tmp
    tmp=$(mktemp)
    
    jq "(.phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\")).retries += 1" "$TASKS_FILE" > "$tmp" && mv "$tmp" "$TASKS_FILE"
}

get_retry_count() {
    local phase="$1"
    local task_id="$2"
    jq -r ".phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\") | .retries // 0" "$TASKS_FILE"
}

reset_retry_count() {
    local phase="$1"
    local task_id="$2"
    
    local tmp
    tmp=$(mktemp)
    
    jq "(.phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\")).retries = 0" "$TASKS_FILE" > "$tmp" && mv "$tmp" "$TASKS_FILE"
}

reset_task() {
    local phase="$1"
    local task_id="$2"
    
    set_task_status "$phase" "$task_id" "pending"
    reset_retry_count "$phase" "$task_id"
    
    local tmp
    tmp=$(mktemp)
    jq "(.phases[] | select(.id == \"$phase\") | .categories[].tasks[] | select(.id == \"$task_id\")).error = null" "$TASKS_FILE" > "$tmp" && mv "$tmp" "$TASKS_FILE"
}

# =============================================================================
# DEPENDENCY CHECKING
# =============================================================================

check_dependencies() {
    local phase="$1"
    local task_id="$2"
    
    local deps
    deps=$(get_task_dependencies "$phase" "$task_id")
    
    for dep in $deps; do
        local dep_status
        dep_status=$(get_task_status "$phase" "$dep")
        if [[ "$dep_status" != "completed" ]]; then
            echo "$dep"
            return 1
        fi
    done
    
    return 0
}

# =============================================================================
# STATUS DISPLAY
# =============================================================================

print_phase_status() {
    local phase="$1"
    
    echo ""
    echo -e "${BOLD}Phase: $phase${NC}"
    echo ""
    
    local total completed pending failed skipped
    total=$(jq -r ".phases[] | select(.id == \"$phase\") | [.categories[].tasks[]] | length" "$TASKS_FILE")
    completed=$(jq -r ".phases[] | select(.id == \"$phase\") | [.categories[].tasks[] | select(.status == \"completed\")] | length" "$TASKS_FILE")
    pending=$(jq -r ".phases[] | select(.id == \"$phase\") | [.categories[].tasks[] | select(.status == \"pending\")] | length" "$TASKS_FILE")
    failed=$(jq -r ".phases[] | select(.id == \"$phase\") | [.categories[].tasks[] | select(.status == \"failed\")] | length" "$TASKS_FILE")
    skipped=$(jq -r ".phases[] | select(.id == \"$phase\") | [.categories[].tasks[] | select(.status == \"skipped\")] | length" "$TASKS_FILE")
    
    echo "  Total:     $total"
    echo -e "  ${GREEN}Completed:${NC} $completed"
    echo -e "  ${BLUE}Pending:${NC}   $pending"
    echo -e "  ${RED}Failed:${NC}    $failed"
    echo -e "  ${YELLOW}Skipped:${NC}   $skipped"
    echo ""
    
    # Progress bar
    local pct=0
    if [[ $total -gt 0 ]]; then
        pct=$((completed * 100 / total))
    fi
    local filled=$((pct / 2))
    local empty=$((50 - filled))
    
    printf "  Progress: ["
    printf "%${filled}s" | tr ' ' '█'
    printf "%${empty}s" | tr ' ' '░'
    printf "] %d%%\n" "$pct"
    echo ""
}

print_all_status() {
    local phases
    phases=$(jq -r ".phases[].id" "$TASKS_FILE")
    
    for phase in $phases; do
        print_phase_status "$phase"
    done
}

print_task_stats() {
    local phase="$1"
    print_phase_status "$phase"
}
