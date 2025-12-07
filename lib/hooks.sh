#!/usr/bin/env bash
# =============================================================================
# integration.bash - Shell Hooks and Traps
# =============================================================================

# ---------------------------------------------------------------------------
# Pre-exec/Pre-cmd hooks
# ---------------------------------------------------------------------------
__ag_log_cmd() {
  local cmd="$1"
  local ec="$2"
  local timestamp
  timestamp="$(date -Ins 2>/dev/null || date)"
  
  if [[ -n "${AG_CMD_LOG_FILE:-}" ]]; then
    # JSONL format: escape quotes and backslashes
    local safe_cmd="${cmd//\\/\\\\}"
    safe_cmd="${safe_cmd//\"/\\\"}"
    echo "{\"timestamp\":\"$timestamp\",\"command\":\"$safe_cmd\",\"exit_code\":$ec}" >> "$AG_CMD_LOG_FILE"
  fi
}

__ag_preexec() {
  __ag_last_command="$BASH_COMMAND"
  if command -v date > /dev/null 2>&1; then
    __ag_cmd_start_ms="$(date +%s%3N 2>/dev/null || echo 0)"
  else
    __ag_cmd_start_ms=0
  fi
}

__ag_precmd() {
  local ec=$?
  if [[ -n "$__ag_last_command" ]]; then
    # Log all commands (no filtering)
    __ag_log_cmd "$__ag_last_command" "$ec"
    __ag_last_command=""
  fi
}

# ---------------------------------------------------------------------------
# Shell Integration Survival - Hooks into DEBUG/PROMPT_COMMAND
# ---------------------------------------------------------------------------
if [[ "${VSCODE_INJECTION:-}" == "1" ]]; then
  __ag_late_inject() {
    if [[ "$__ag_injected" == "0" ]]; then
      __ag_injected=1
      local vsc_trap
      vsc_trap="$(trap -p DEBUG | sed -n "s/^trap -- '\(.*\)' DEBUG$/\1/p")"
      if [[ -n "$vsc_trap" ]]; then
        trap '__ag_preexec; '"$vsc_trap" DEBUG
      else
        trap '__ag_preexec' DEBUG
      fi
      if [[ -n "${PROMPT_COMMAND:-}" ]]; then
        PROMPT_COMMAND="__ag_precmd; ${PROMPT_COMMAND}"
      else
        PROMPT_COMMAND="__ag_precmd"
      fi
      PROMPT_COMMAND="${PROMPT_COMMAND//__ag_late_inject; /}"
      PROMPT_COMMAND="${PROMPT_COMMAND//; __ag_late_inject/}"
    fi
  }
  PROMPT_COMMAND="__ag_late_inject; ${PROMPT_COMMAND:-}"
else
  trap '__ag_preexec' DEBUG
  PROMPT_COMMAND="__ag_precmd; ${PROMPT_COMMAND:-}"
fi

# EXIT trap for non-interactive shells (run_command context)
# This ensures logging happens even when PROMPT_COMMAND doesn't fire
trap '__ag_precmd' EXIT

# ---------------------------------------------------------------------------
# Command Interception for Async Handling
# ---------------------------------------------------------------------------
# Wrap command execution to detect background commands and use ag_async
__ag_command_wrapper() {
  local cmd="$*"
  
  # Check if command ends with & (background)
  if [[ "$cmd" =~ \&[[:space:]]*$ ]]; then
    # Strip the & and use ag_async
    cmd="${cmd%&}"
    cmd="${cmd%% }"  # Remove trailing spaces
    echo "[AG-ASYNC] Intercepted background command: $cmd" >&2
    ag_async 500 bash -c "$cmd"
  else
    # Execute normally
    eval "$cmd"
  fi
}

# Inject into PROMPT_COMMAND
if [[ -z "${PROMPT_COMMAND:-}" ]]; then
  PROMPT_COMMAND="__ag_precmd"
else
  # Remove any existing __ag_precmd
  PROMPT_COMMAND="${PROMPT_COMMAND//__ag_precmd; /}"
  PROMPT_COMMAND="${PROMPT_COMMAND//; __ag_precmd/}"
  PROMPT_COMMAND="__ag_precmd; ${PROMPT_COMMAND}"
fi
