#!/bin/bash
# =============================================================================
# PROMPT - Prompt generation and context assembly
# =============================================================================

# =============================================================================
# PROMPT GENERATION
# =============================================================================

generate_task_prompt() {
    local phase="$1"
    local task_id="$2"
    local error_context="${3:-}"
    
    local prompt=""
    
    # 1. Add base prompt
    local base_prompt="$PROMPTS_DIR/base-prompt.md"
    if [[ -f "$base_prompt" ]]; then
        prompt+="$(cat "$base_prompt")"
        prompt+=$'\n\n'
    fi
    
    # 2. Add phase-specific context if exists
    local phase_prompt="$PROMPTS_DIR/${phase}.md"
    if [[ -f "$phase_prompt" ]]; then
        prompt+="## Phase Context"
        prompt+=$'\n\n'
        prompt+="$(cat "$phase_prompt")"
        prompt+=$'\n\n'
    fi
    
    # 3. Add error patterns if exists
    local error_patterns="$PROMPTS_DIR/error-patterns.md"
    if [[ -f "$error_patterns" ]]; then
        prompt+="## Common Error Patterns to Avoid"
        prompt+=$'\n\n'
        prompt+="$(cat "$error_patterns")"
        prompt+=$'\n\n'
    fi
    
    # 4. Add learnings if enabled
    if [[ "$LEARNING_ENABLED" == "true" ]]; then
        local learnings
        learnings=$(get_recent_learnings "$LEARNING_INJECT_LAST")
        if [[ -n "$learnings" ]]; then
            prompt+="## Previous Learnings"
            prompt+=$'\n\n'
            prompt+="These are lessons learned from previous tasks. Apply them to avoid repeating mistakes:"
            prompt+=$'\n\n'
            prompt+="$learnings"
            prompt+=$'\n\n'
        fi
    fi
    
    # 5. Add verification commands for the language
    prompt+="## Verification Commands"
    prompt+=$'\n\n'
    prompt+="After implementing, run these commands to verify your changes:"
    prompt+=$'\n\n```bash\n'
    for cmd in "${VERIFY_COMMANDS[@]}"; do
        prompt+="$cmd"
        prompt+=$'\n'
    done
    prompt+=$'```\n\n'
    
    # 6. Add task details
    prompt+="## Current Task"
    prompt+=$'\n\n'
    
    local task_title task_desc task_category
    task_title=$(get_task_title "$phase" "$task_id")
    task_desc=$(get_task_description "$phase" "$task_id")
    task_category=$(get_task_category "$phase" "$task_id")
    
    prompt+="**Task ID**: $task_id"
    prompt+=$'\n'
    prompt+="**Category**: $task_category"
    prompt+=$'\n'
    prompt+="**Title**: $task_title"
    prompt+=$'\n\n'
    prompt+="**Description**:"
    prompt+=$'\n\n'
    prompt+="$task_desc"
    prompt+=$'\n\n'
    
    # 7. Add dependencies if any
    local deps
    deps=$(get_task_dependencies "$phase" "$task_id")
    if [[ -n "$deps" ]]; then
        prompt+="**Dependencies** (these tasks are already completed):"
        prompt+=$'\n'
        for dep in $deps; do
            local dep_title
            dep_title=$(get_task_title "$phase" "$dep")
            prompt+="- $dep: $dep_title"
            prompt+=$'\n'
        done
        prompt+=$'\n'
    fi
    
    # 8. Add error context if retrying
    if [[ -n "$error_context" ]]; then
        prompt+="## Previous Attempt Failed"
        prompt+=$'\n\n'
        prompt+="The previous attempt failed with these errors. Fix them:"
        prompt+=$'\n\n```\n'
        prompt+="$error_context"
        prompt+=$'\n```\n\n'
    fi
    
    # 9. Add final instructions
    prompt+="## Instructions"
    prompt+=$'\n\n'
    prompt+="1. Implement the task as described"
    prompt+=$'\n'
    prompt+="2. Run verification commands"
    prompt+=$'\n'
    prompt+="3. If verification fails, fix and retry (max 3 attempts)"
    prompt+=$'\n'
    prompt+="4. End with TASK_COMPLETED, TASK_BLOCKED, or TASK_FAILED"
    prompt+=$'\n'
    
    echo "$prompt"
}

# =============================================================================
# PHASE EXECUTION
# =============================================================================

run_phase() {
    local phase="$1"
    local task_filter="$2"
    local task_from="$3"
    local task_to="$4"
    local category_filter="$5"
    local dry_run="$6"
    local interactive="$7"
    
    # Get tasks to run
    local task_ids=""
    
    if [[ -n "$task_filter" ]]; then
        task_ids="$task_filter"
    elif [[ -n "$task_from" || -n "$task_to" ]]; then
        task_ids=$(get_tasks_in_range "$phase" "$task_from" "$task_to")
    elif [[ -n "$category_filter" ]]; then
        task_ids=$(get_tasks_by_category "$phase" "$category_filter")
    else
        task_ids=$(get_pending_task_ids "$phase")
    fi
    
    if [[ -z "$task_ids" ]]; then
        log_success "No pending tasks to run!"
        return 0
    fi
    
    # Print initial stats
    print_task_stats "$phase"
    
    # Run tasks
    local failed_tasks=()
    
    for task_id in $task_ids; do
        if ! run_single_task "$phase" "$task_id" "$dry_run" "$interactive"; then
            failed_tasks+=("$task_id")
            
            if [[ "$ON_FAILURE" == "pause" ]]; then
                # Already handled in failure handler
                :
            fi
        fi
    done
    
    # Final summary
    echo ""
    log_separator "="
    log_info "Phase execution complete"
    print_task_stats "$phase"
    
    if [[ ${#failed_tasks[@]} -gt 0 ]]; then
        log_error "Failed tasks: ${failed_tasks[*]}"
        return 1
    else
        log_success "All tasks completed successfully!"
        return 0
    fi
}

run_single_task() {
    local phase="$1"
    local task_id="$2"
    local dry_run="$3"
    local interactive="$4"
    
    local task_title task_status
    task_title=$(get_task_title "$phase" "$task_id")
    task_status=$(get_task_status "$phase" "$task_id")
    
    # Skip if already completed or skipped
    if [[ "$task_status" == "completed" ]]; then
        log_info "Task $task_id already completed, skipping"
        return 0
    fi
    
    if [[ "$task_status" == "skipped" ]]; then
        log_info "Task $task_id was skipped"
        return 0
    fi
    
    # Check dependencies
    local unmet_dep
    if ! unmet_dep=$(check_dependencies "$phase" "$task_id"); then
        log_warn "Task $task_id blocked by incomplete dependency: $unmet_dep"
        return 0
    fi
    
    log_task_header "$task_id" "$task_title"
    
    # Dry run mode
    if [[ "$dry_run" == "true" ]]; then
        echo -e "${YELLOW}[DRY RUN] Would execute task $task_id: $task_title${NC}"
        return 0
    fi
    
    # Interactive mode
    if [[ "$interactive" == "true" ]]; then
        echo -e "${CYAN}Press Enter to run task $task_id or 's' to skip...${NC}"
        read -r response
        if [[ "$response" == "s" ]]; then
            log_info "Skipping task $task_id"
            set_task_status "$phase" "$task_id" "skipped"
            return 0
        fi
    fi
    
    log_task_start "$task_id" "$task_title"
    
    # Generate prompt
    local prompt
    prompt=$(generate_task_prompt "$phase" "$task_id")
    
    # Execute with Claude
    log_info "Executing Claude Code for task $task_id..."
    
    local output_file
    output_file=$(mktemp)
    local exit_code=0
    
    cd "$PROJECT_ROOT" || return 1
    
    # Run Claude
    if echo "$prompt" | $CLAUDE_CMD $AI_FLAGS > "$output_file" 2>&1; then
        exit_code=0
    else
        exit_code=$?
    fi
    
    local response
    response=$(cat "$output_file")
    
    # Log output
    if [[ "$OUTPUT_TERMINAL" == "true" ]]; then
        echo "$response"
    fi
    
    if [[ "$OUTPUT_LOG_FILE" == "true" && -n "$CURRENT_LOG_FILE" ]]; then
        echo "=== Task $task_id Output ===" >> "$CURRENT_LOG_FILE"
        echo "$response" >> "$CURRENT_LOG_FILE"
    fi
    
    # Parse status
    local status
    status=$(parse_response_status "$response")
    
    rm -f "$output_file"
    
    # Handle result
    case "$status" in
        completed)
            log_success "Task $task_id marked as completed"
            
            # Run verification
            local verify_output
            verify_output=$(mktemp)
            if run_verification 2>&1 | tee "$verify_output"; then
                log_success "Task $task_id verified successfully"
                set_task_status "$phase" "$task_id" "completed"
                
                # Commit if enabled
                if [[ "$COMMIT_AFTER_TASK" == "true" && "$COMMIT_ENABLED" == "true" ]]; then
                    commit_task_changes "$phase" "$task_id" "$task_title"
                fi
                
                rm -f "$verify_output"
                return 0
            else
                local verify_errors
                verify_errors=$(cat "$verify_output")
                rm -f "$verify_output"
                
                log_error "Verification failed despite TASK_COMPLETED"
                handle_failure "$phase" "$task_id" "verification_failed" "$verify_errors"
                return 1
            fi
            ;;
        
        blocked|failed)
            local error
            error=$(extract_error_message "$response")
            log_error "Task $task_id $status: $error"
            set_task_error "$phase" "$task_id" "$error"
            handle_failure "$phase" "$task_id" "$status" "$error"
            return 1
            ;;
        
        unclear)
            log_warn "Task $task_id status unclear - checking verification"
            if run_quick_verify; then
                log_success "Verification passed - marking complete"
                set_task_status "$phase" "$task_id" "completed"
                
                if [[ "$COMMIT_AFTER_TASK" == "true" && "$COMMIT_ENABLED" == "true" ]]; then
                    commit_task_changes "$phase" "$task_id" "$task_title"
                fi
                return 0
            else
                log_error "Verification failed"
                set_task_status "$phase" "$task_id" "failed"
                handle_failure "$phase" "$task_id" "failed" "No completion marker and verification failed"
                return 1
            fi
            ;;
    esac
}

# =============================================================================
# FAILURE HANDLING
# =============================================================================

handle_failure() {
    local phase="$1"
    local task_id="$2"
    local failure_type="$3"
    local error_context="${4:-}"
    
    case "$ON_FAILURE" in
        pause)
            log_error "Task $task_id $failure_type. Pausing."
            echo -e "${YELLOW}Options: [Enter] continue, [r] retry, [q] quit${NC}"
            read -r response
            case "$response" in
                r)
                    log_info "Retrying task $task_id..."
                    reset_task "$phase" "$task_id"
                    run_single_task_with_feedback "$phase" "$task_id" "$error_context"
                    ;;
                q)
                    log_info "Quitting..."
                    exit 1
                    ;;
                *)
                    log_info "Continuing to next task..."
                    ;;
            esac
            ;;
        
        skip)
            log_warn "Skipping failed task $task_id"
            set_task_status "$phase" "$task_id" "skipped"
            ;;
        
        retry)
            local retries
            retries=$(get_retry_count "$phase" "$task_id")
            if [[ $retries -lt $MAX_RETRIES ]]; then
                log_info "Retrying task $task_id (attempt $((retries + 1))/$MAX_RETRIES)"
                increment_retry_count "$phase" "$task_id"
                sleep 2
                run_single_task_with_feedback "$phase" "$task_id" "$error_context"
            else
                log_error "Max retries exceeded for task $task_id"
                set_task_status "$phase" "$task_id" "failed"
            fi
            ;;
    esac
}

run_single_task_with_feedback() {
    local phase="$1"
    local task_id="$2"
    local error_context="$3"
    
    local task_title
    task_title=$(get_task_title "$phase" "$task_id")
    
    log_task_header "$task_id" "$task_title (RETRY)"
    log_task_start "$task_id" "$task_title"
    
    # Generate prompt with error context
    local prompt
    prompt=$(generate_task_prompt "$phase" "$task_id" "$error_context")
    
    log_info "Retrying with error feedback..."
    
    local output_file
    output_file=$(mktemp)
    
    cd "$PROJECT_ROOT" || return 1
    
    echo "$prompt" | $CLAUDE_CMD $AI_FLAGS > "$output_file" 2>&1
    
    local response
    response=$(cat "$output_file")
    rm -f "$output_file"
    
    if [[ "$OUTPUT_TERMINAL" == "true" ]]; then
        echo "$response"
    fi
    
    local status
    status=$(parse_response_status "$response")
    
    if [[ "$status" == "completed" ]]; then
        if run_verification; then
            log_success "Task $task_id completed on retry!"
            set_task_status "$phase" "$task_id" "completed"
            
            # Capture learning
            if [[ -n "$error_context" ]]; then
                local fix_desc
                fix_desc=$(extract_fix_description "$response" "$error_context")
                capture_learning "$task_id" "$error_context" "$fix_desc"
            fi
            
            if [[ "$COMMIT_AFTER_TASK" == "true" && "$COMMIT_ENABLED" == "true" ]]; then
                commit_task_changes "$phase" "$task_id" "$task_title"
            fi
            
            return 0
        fi
    fi
    
    log_error "Task $task_id still failed after retry"
    set_task_status "$phase" "$task_id" "failed"
    return 1
}

# =============================================================================
# GIT COMMIT
# =============================================================================

commit_task_changes() {
    local phase="$1"
    local task_id="$2"
    local task_title="$3"
    
    cd "$PROJECT_ROOT" || return 1
    
    # Check for changes
    if git diff --quiet && git diff --cached --quiet; then
        log_debug "No changes to commit"
        return 0
    fi
    
    log_info "Committing changes..."
    
    git add -A
    
    local message
    message=$(echo "$COMMIT_MESSAGE_TEMPLATE" | \
        sed "s/{phase}/$phase/g" | \
        sed "s/{task_id}/$task_id/g" | \
        sed "s/{task_title}/$task_title/g")
    
    if git commit -m "$message

Co-Authored-By: Claude <noreply@anthropic.com>"; then
        log_success "Changes committed"
        return 0
    else
        log_warn "Commit failed"
        return 1
    fi
}
