#!/bin/bash
# =============================================================================
# PLAN - Plan file synchronization
# =============================================================================

# =============================================================================
# PLAN UPDATES
# =============================================================================

mark_task_criteria_completed() {
    local phase="$1"
    local task_id="$2"
    
    if [[ ! -d "$PLANS_DIR" ]]; then
        log_debug "Plans directory not configured"
        return 0
    fi
    
    # Find the plan file for this phase
    local plan_file
    plan_file=$(jq -r ".phases[] | select(.id == \"$phase\") | .plan_file // empty" "$TASKS_FILE")
    
    if [[ -z "$plan_file" ]]; then
        log_debug "No plan file for phase $phase"
        return 0
    fi
    
    # Resolve relative path
    if [[ "$plan_file" == .* ]]; then
        plan_file="$PROJECT_ROOT/${plan_file#./}"
    elif [[ "$plan_file" != /* ]]; then
        plan_file="$PROJECT_ROOT/$plan_file"
    fi
    
    if [[ ! -f "$plan_file" ]]; then
        log_debug "Plan file not found: $plan_file"
        return 0
    fi
    
    log_info "Updating plan file: $plan_file"
    
    # Find and mark the task's acceptance criteria
    # Look for patterns like "#### Task 1.1" or "### 1.1"
    local in_task=false
    local tmp_file
    tmp_file=$(mktemp)
    
    while IFS= read -r line; do
        # Check if we're entering this task's section
        if echo "$line" | grep -qE "^#{2,4}.*\b$task_id\b"; then
            in_task=true
            echo "$line" >> "$tmp_file"
            continue
        fi
        
        # Check if we're leaving the task section (new heading)
        if $in_task && echo "$line" | grep -qE "^#{2,4}"; then
            in_task=false
        fi
        
        # Mark checkboxes as complete within the task section
        if $in_task && echo "$line" | grep -qE "^[[:space:]]*- \[ \]"; then
            line=$(echo "$line" | sed 's/- \[ \]/- [x]/')
        fi
        
        echo "$line" >> "$tmp_file"
    done < "$plan_file"
    
    mv "$tmp_file" "$plan_file"
    
    log_success "Marked task $task_id criteria as complete in plan"
}

# =============================================================================
# PLAN PARSING (for task generation)
# =============================================================================

parse_plan_tasks() {
    local plan_file="$1"
    local phase_id="$2"
    
    if [[ ! -f "$plan_file" ]]; then
        log_error "Plan file not found: $plan_file"
        return 1
    fi
    
    # This is a placeholder for future task generation from plans
    # For now, users create tasks.json manually
    
    log_info "Plan parsing is a future feature"
    log_info "Please create tasks in .ralph/tasks.json manually"
}
