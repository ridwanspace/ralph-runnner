#!/bin/bash
# =============================================================================
# LOGGING - Terminal and file logging utilities
# =============================================================================

# Colors
if [[ -t 1 ]]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[0;33m'
    BLUE='\033[0;34m'
    MAGENTA='\033[0;35m'
    CYAN='\033[0;36m'
    BOLD='\033[1m'
    NC='\033[0m'
else
    RED=''
    GREEN=''
    YELLOW=''
    BLUE=''
    MAGENTA=''
    CYAN=''
    BOLD=''
    NC=''
fi

# Current log file
CURRENT_LOG_FILE=""

# =============================================================================
# LOGGING FUNCTIONS
# =============================================================================

init_logging() {
    local phase="$1"
    local timestamp
    timestamp=$(date +%Y%m%d_%H%M%S)
    
    if [[ -n "$LOGS_DIR" ]]; then
        mkdir -p "$LOGS_DIR"
        CURRENT_LOG_FILE="$LOGS_DIR/${phase}_${timestamp}.log"
        echo "=== Ralph Runner Log - $(date) ===" > "$CURRENT_LOG_FILE"
    fi
}

_log() {
    local level="$1"
    local color="$2"
    local message="$3"
    
    local timestamp
    timestamp=$(date +"%H:%M:%S")
    
    # Terminal output
    if [[ "$OUTPUT_TERMINAL" == "true" ]]; then
        echo -e "${color}[$level]${NC} $message"
    fi
    
    # File output
    if [[ "$OUTPUT_LOG_FILE" == "true" && -n "$CURRENT_LOG_FILE" ]]; then
        echo "[$timestamp] [$level] $message" >> "$CURRENT_LOG_FILE"
    fi
}

log_info() {
    _log "INFO" "$BLUE" "$1"
}

log_success() {
    _log "OK" "$GREEN" "$1"
}

log_warn() {
    _log "WARN" "$YELLOW" "$1"
}

log_error() {
    _log "ERROR" "$RED" "$1"
}

log_debug() {
    if [[ "${LOG_VERBOSE:-false}" == "true" ]]; then
        _log "DEBUG" "$MAGENTA" "$1"
    fi
}

# =============================================================================
# FORMATTED OUTPUT
# =============================================================================

log_separator() {
    local char="${1:-=}"
    local width=70
    printf '%*s\n' "$width" '' | tr ' ' "$char"
}

log_phase_header() {
    local phase="$1"
    echo ""
    log_separator "="
    echo -e "${BOLD}${CYAN}  RALPH RUNNER - $phase${NC}"
    log_separator "="
    echo ""
}

log_task_header() {
    local task_id="$1"
    local task_title="$2"
    echo ""
    log_separator "-"
    echo -e "${BOLD}Task $task_id: $task_title${NC}"
    log_separator "-"
}

log_task_start() {
    local task_id="$1"
    local task_title="$2"
    log_info "Starting task $task_id: $task_title"
}

log_task_complete() {
    local task_id="$1"
    local summary="${2:-}"
    log_success "Task $task_id completed"
    if [[ -n "$summary" ]]; then
        echo "  Summary: $summary"
    fi
}

log_task_failed() {
    local task_id="$1"
    local error="${2:-Unknown error}"
    log_error "Task $task_id failed: $error"
}

# =============================================================================
# PROGRESS LOGGING
# =============================================================================

PROGRESS_FILE=""

log_progress() {
    local message="$1"
    
    if [[ -z "$PROGRESS_FILE" && -n "$RALPH_DIR" ]]; then
        PROGRESS_FILE="$RALPH_DIR/progress.txt"
    fi
    
    if [[ -n "$PROGRESS_FILE" ]]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] $message" >> "$PROGRESS_FILE"
    fi
}

log_learning() {
    local task_id="$1"
    local learning="$2"
    
    log_progress "[LEARNING] Task $task_id: $learning"
}
