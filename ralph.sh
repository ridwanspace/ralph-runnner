#!/bin/bash
# =============================================================================
# RALPH RUNNER - Language-Agnostic Autonomous Task Execution for Claude Code
# =============================================================================
# Usage:
#   ralph init                    # Initialize project with Claude scan
#   ralph run <phase> [options]   # Execute tasks
#   ralph status [phase]          # Show status
#   ralph reset <phase> <task>    # Reset task
#   ralph learn [options]         # Learning system commands
# =============================================================================

set -euo pipefail

VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load libraries
source "$SCRIPT_DIR/lib/core.sh"
source "$SCRIPT_DIR/lib/logging.sh"
source "$SCRIPT_DIR/lib/tasks.sh"
source "$SCRIPT_DIR/lib/verify.sh"
source "$SCRIPT_DIR/lib/prompt.sh"
source "$SCRIPT_DIR/lib/learning.sh"
source "$SCRIPT_DIR/lib/plan.sh"
source "$SCRIPT_DIR/lib/circuit_breaker.sh"
source "$SCRIPT_DIR/lib/rate_limiter.sh"

# =============================================================================
# COMMAND ROUTING
# =============================================================================

print_version() {
    echo "ralph-runner v$VERSION"
}

print_help() {
    cat << 'EOF'
Ralph Runner - Autonomous Task Execution for Claude Code

USAGE:
    ralph <command> [options]

COMMANDS:
    init                Initialize Ralph in current project
    run <phase>         Run tasks in a phase
    status [phase]      Show task status
    reset <phase> <id>  Reset a task to pending
    skip <phase> <id>   Mark a task as skipped
    learn               Learning system commands
    version             Show version
    help                Show this help

RUN OPTIONS:
    --task <id>         Run specific task (e.g., --task 1.1)
    --from <id>         Start from task (inclusive)
    --to <id>           End at task (inclusive)
    --category <num>    Run only tasks in category
    --dry-run           Show what would run without executing
    --interactive       Pause for confirmation between tasks

INIT OPTIONS:
    --skip-scan         Create templates without Claude scan
    --language <lang>   Preset language (go, python, typescript, rust)

LEARN OPTIONS:
    --stats             Show learning statistics
    --list              List all learnings
    --sync              Sync patterns to error-patterns.md
    --cleanup <n>       Keep only last N learnings

EXAMPLES:
    ralph init                           # Initialize with Claude scan
    ralph run phase1                     # Run all pending Phase 1 tasks
    ralph run phase1 --task 1.1          # Run specific task
    ralph run phase1 --from 1.1 --to 1.4 # Run range of tasks
    ralph status                         # Show all phases status
    ralph learn --stats                  # Show learning statistics

For more information, visit: https://github.com/ridwanspace/ralph-runnner
EOF
}

# =============================================================================
# INIT COMMAND
# =============================================================================

cmd_init() {
    local skip_scan=false
    local language=""

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --skip-scan) skip_scan=true; shift ;;
            --language) language="$2"; shift 2 ;;
            *) log_error "Unknown init option: $1"; exit 1 ;;
        esac
    done

    log_info "Initializing Ralph Runner..."

    # Check if already initialized
    if [[ -d ".ralph" ]]; then
        log_warn ".ralph directory already exists"
        echo -n "Reinitialize? This will overwrite existing config. (y/N) "
        read -r response
        if [[ "$response" != "y" && "$response" != "Y" ]]; then
            log_info "Aborted"
            exit 0
        fi
    fi

    # Create directory structure
    mkdir -p .ralph/{prompts,learnings,logs}

    if [[ "$skip_scan" == "true" ]]; then
        # Copy templates without Claude scan
        init_from_templates "$language"
    else
        # Use Claude to scan and generate config
        init_with_claude_scan "$language"
    fi

    log_success "Ralph Runner initialized!"
    log_info "Next steps:"
    echo "  1. Review .ralph/ralph.yaml"
    echo "  2. Edit .ralph/prompts/base-prompt.md"
    echo "  3. Create tasks in .ralph/tasks.json"
    echo "  4. Run: ralph run phase1"
}

init_from_templates() {
    local language="${1:-custom}"
    
    log_info "Creating templates..."
    
    # Create ralph.yaml
    cat > .ralph/ralph.yaml << EOF
# Ralph Runner Configuration
version: "1.0"

project:
  name: "$(basename "$(pwd)")"
  description: "Your project description"
  language: "$language"

ai:
  backend: "claude"
  flags: "-p --dangerously-skip-permissions"

verification:
  preset: "$language"
  max_retries: 3
  timeout: 300

prompts:
  base: ".ralph/prompts/base-prompt.md"

tasks:
  file: ".ralph/tasks.json"

phases:
  enabled: true
  plans_dir: "./plans"

learning:
  enabled: true
  dir: ".ralph/learnings"
  inject_last: 10

commit:
  enabled: true
  after_task: true
  message_template: "feat({phase}): complete task {task_id} - {task_title}"

failure:
  mode: "pause"
  max_retries: 2

output:
  terminal: true
  log_file: true
  log_dir: ".ralph/logs"
EOF

    # Create base prompt
    cat > .ralph/prompts/base-prompt.md << 'EOF'
# Project Context

You are executing a task as part of an automated workflow.

## Critical Rules

1. **Read before writing** - Always read existing files before modifying
2. **Follow existing patterns** - Match the style of existing code
3. **Be explicit** - State what you created/modified
4. **Report blockers** - If something prevents completion, say so clearly

## Self-Retry Protocol (IMPORTANT)

You are responsible for running verification and fixing errors yourself.

### Required Workflow:

1. **Implement your changes** - Write the code for the task
2. **Run verification** - Execute the verification commands
3. **If verification passes** → End with `TASK_COMPLETED`
4. **If verification fails** → Fix the errors and go back to step 2

### Retry Loop (Max 3 attempts):

```
Attempt 1: Implement → Verify
  ├─ Pass? → TASK_COMPLETED
  └─ Fail? → Fix errors

Attempt 2: Verify again
  ├─ Pass? → TASK_COMPLETED
  └─ Fail? → Fix errors

Attempt 3: Verify again
  ├─ Pass? → TASK_COMPLETED
  └─ Fail? → TASK_FAILED: describe what you couldn't fix
```

## Completion Markers

End your response with ONE of these markers:

- `TASK_COMPLETED` - Task finished AND verification passed
- `TASK_BLOCKED: <reason>` - Cannot proceed, need human help
- `TASK_FAILED: <error>` - Could not complete after 3 verification attempts
EOF

    # Create empty tasks.json
    cat > .ralph/tasks.json << 'EOF'
{
  "version": "1.0",
  "project": "my-project",
  "phases": [
    {
      "id": "phase1",
      "name": "Phase 1",
      "plan_file": null,
      "categories": [
        {
          "id": "1",
          "name": "Category 1",
          "tasks": [
            {
              "id": "1.1",
              "title": "First Task",
              "description": "Description of the task",
              "status": "pending",
              "depends_on": [],
              "retries": 0
            }
          ]
        }
      ]
    }
  ]
}
EOF

    log_success "Templates created"
}

init_with_claude_scan() {
    local language="${1:-}"
    
    log_info "Scanning project with Claude..."
    
    # Check if Claude is available
    if ! command -v claude &> /dev/null; then
        log_error "Claude CLI not found. Install it or use --skip-scan"
        exit 1
    fi

    # Create init prompt
    local init_prompt="$SCRIPT_DIR/templates/init-prompt.md"
    if [[ ! -f "$init_prompt" ]]; then
        log_warn "Init prompt template not found, using default scan"
        init_from_templates "$language"
        return
    fi

    # Run Claude to scan project
    local prompt
    prompt=$(cat "$init_prompt")
    if [[ -n "$language" ]]; then
        prompt="$prompt

Hint: The user specified language preference: $language"
    fi

    echo "$prompt" | claude -p --dangerously-skip-permissions

    # Verify files were created
    if [[ -f ".ralph/ralph.yaml" ]]; then
        log_success "Claude generated configuration"
    else
        log_warn "Claude didn't create config, using templates"
        init_from_templates "$language"
    fi
}

# =============================================================================
# RUN COMMAND
# =============================================================================

cmd_run() {
    if [[ $# -lt 1 ]]; then
        log_error "Phase required. Usage: ralph run <phase> [options]"
        exit 1
    fi

    local phase="$1"
    shift

    # Load config
    load_config

    # Parse options
    local task_filter=""
    local task_from=""
    local task_to=""
    local category_filter=""
    local dry_run=false
    local interactive=false

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --task) task_filter="$2"; shift 2 ;;
            --from) task_from="$2"; shift 2 ;;
            --to) task_to="$2"; shift 2 ;;
            --category) category_filter="$2"; shift 2 ;;
            --dry-run) dry_run=true; shift ;;
            --interactive) interactive=true; shift ;;
            *) log_error "Unknown run option: $1"; exit 1 ;;
        esac
    done

    # Initialize logging
    init_logging "$phase"

    # Initialize learning system
    init_learnings

    log_phase_header "$phase"

    # Run the phase
    run_phase "$phase" "$task_filter" "$task_from" "$task_to" "$category_filter" "$dry_run" "$interactive"
}

# =============================================================================
# STATUS COMMAND
# =============================================================================

cmd_status() {
    load_config

    local phase="${1:-}"
    
    if [[ -n "$phase" ]]; then
        print_phase_status "$phase"
    else
        print_all_status
    fi
}

# =============================================================================
# RESET COMMAND
# =============================================================================

cmd_reset() {
    if [[ $# -lt 2 ]]; then
        log_error "Usage: ralph reset <phase> <task_id>"
        exit 1
    fi

    load_config
    
    local phase="$1"
    local task_id="$2"

    reset_task "$phase" "$task_id"
    log_success "Reset task $task_id to pending"
}

# =============================================================================
# SKIP COMMAND
# =============================================================================

cmd_skip() {
    if [[ $# -lt 2 ]]; then
        log_error "Usage: ralph skip <phase> <task_id>"
        exit 1
    fi

    load_config
    
    local phase="$1"
    local task_id="$2"

    set_task_status "$phase" "$task_id" "skipped"
    log_success "Marked task $task_id as skipped"
}

# =============================================================================
# LEARN COMMAND
# =============================================================================

cmd_learn() {
    load_config >/dev/null 2>&1 || true
    
    if [[ $# -lt 1 ]]; then
        learning_stats
        return
    fi

    case "$1" in
        --stats) learning_stats ;;
        --list) learning_list ;;
        --sync) learning_sync ;;
        --cleanup)
            local keep="${2:-50}"
            learning_cleanup "$keep"
            ;;
        *) log_error "Unknown learn option: $1"; exit 1 ;;
    esac
}

# =============================================================================
# MAIN ENTRY POINT
# =============================================================================

main() {
    if [[ $# -lt 1 ]]; then
        print_help
        exit 0
    fi

    local command="$1"
    shift

    case "$command" in
        init) cmd_init "$@" ;;
        run) cmd_run "$@" ;;
        status) cmd_status "$@" ;;
        reset) cmd_reset "$@" ;;
        skip) cmd_skip "$@" ;;
        learn) cmd_learn "$@" ;;
        version|--version|-v) print_version ;;
        help|--help|-h) print_help ;;
        *) 
            log_error "Unknown command: $command"
            print_help
            exit 1
            ;;
    esac
}

main "$@"
