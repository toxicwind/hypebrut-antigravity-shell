#!/usr/bin/env bash
# =============================================================================
# antigravity-init.bash - Shell initialization and MITM
# =============================================================================
# Sourced by bash as init file - sets up command logging, async, and env
# =============================================================================

set +u
unalias -a 2>/dev/null || true

# ---------------------------------------------------------------------------
# Session Setup
# ---------------------------------------------------------------------------
AG_SESSION_ID="${AG_SESSION_ID:-}"
if [[ -z "$AG_SESSION_ID" ]]; then
  if command -v uuidgen > /dev/null 2>&1; then
    AG_SESSION_ID="ag-$(uuidgen)"
  else
    AG_SESSION_ID="ag-standalone-$(date +%s)-$$"
  fi
  export AG_SESSION_ID
fi

export AG_TERMINAL_ID="${AG_TERMINAL_ID:-term-$$}"
export AG_CMD_LOG_FILE="${AG_CMD_LOG_FILE:-/tmp/hb-antigravity-commands-${AG_SESSION_ID}.log}"
export AG_ASYNC_LOG_DIR="${AG_ASYNC_LOG_DIR:-/tmp/ag-async-logs-${AG_SESSION_ID}}"

# Debugging/telemetry
: "${AG_DEBUG_MODE:=0}"
: "${AG_TELEMETRY_FILE:=/tmp/ag-telemetry-${AG_SESSION_ID}.jsonl}"
: "${AG_ERROR_TRACE_FILE:=/tmp/ag-errors-${AG_SESSION_ID}.jsonl}"
: "${AG_TIMING_LOG:=/tmp/ag-timing-${AG_SESSION_ID}.jsonl}"

mkdir -p "$AG_ASYNC_LOG_DIR" 2>/dev/null || true

# Terminal settings
stty -echoctl 2>/dev/null || true
export HISTCONTROL=ignoredups
export HISTSIZE=1000
export HISTFILESIZE=2000

# ---------------------------------------------------------------------------
# Load Modules
# ---------------------------------------------------------------------------
# Get directory of current script (resolve symlinks)
SOURCE="${BASH_SOURCE[0]}"
while [ -h "$SOURCE" ]; do # resolve $SOURCE until the file is no longer a symlink
  DIR="$( cd -P "$( dirname "$SOURCE" )" && pwd )"
  SOURCE="$(readlink "$SOURCE")"
  [[ $SOURCE != /* ]] && SOURCE="$DIR/$SOURCE" # if $SOURCE was a relative symlink, we need to resolve it relative to the path where the symlink file was located
done
DIR="$( cd -P "$( dirname "$SOURCE" )" && pwd )"

source "$DIR/json-wrappers.bash"
source "$DIR/async.bash"
source "$DIR/integration.bash"

# ---------------------------------------------------------------------------
# Job Control
# ---------------------------------------------------------------------------
set +m
shopt -s huponexit 2>/dev/null || true
trap '' SIGPIPE
trap '' SIGHUP

# Minimal PS1
if [[ -z "${VSCODE_INJECTION:-}" ]]; then
  PS1='\$ '
  export PS1
fi
