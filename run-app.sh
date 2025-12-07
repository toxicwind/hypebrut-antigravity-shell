#!/usr/bin/env bash
# =============================================================================
# antigravity-launch — sandboxed, VS Code–style profile
# =============================================================================
# Goals:
#   - Antigravity uses standard HOME (/home/toxic)
#   - Antigravity state lives under ~/.antigravity/** (extensions, user-data)
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# 0. CONSTANTS
# -----------------------------------------------------------------------------
REAL_HOME="/home/toxic"
AG_ROOT="${REAL_HOME}/.antigravity"

TARGET_BINARY="/usr/share/antigravity/antigravity"
EXTENSIONS_DIR="${AG_ROOT}/extensions"
USER_DATA_DIR="${AG_ROOT}/user-data"

# -----------------------------------------------------------------------------
# PRE-FLIGHT CLEANUP (Aggressive)
# -----------------------------------------------------------------------------
echo ">>> [LAUNCHER] Cleaning up previous sessions..." >&2

# Kill specific conflicting processes
pkill -f "ag-live-feed" || true
pkill -f "ag-cdp-monitor" || true
pkill -f "ag-ls-intercept" || true
pkill -f "tcpdump" || true

# Kill anything holding the CDP port (9222)
if lsof -i :9222 -t >/dev/null 2>&1; then
  echo ">>> [LAUNCHER] Port 9222 in use, killing owner..." >&2
  lsof -i :9222 -t | xargs -r kill -9
fi

# Basic sanity
if [[ ! -x "$TARGET_BINARY" ]]; then
  echo "!!! [LAUNCHER] Antigravity binary missing or not executable: $TARGET_BINARY" >&2
  exit 1
fi



# -----------------------------------------------------------------------------
# 1. Export Environment + Debugging Integration
# -----------------------------------------------------------------------------
# VS Code / Antigravity extension dir override
export VSCODE_EXTENSIONS="${EXTENSIONS_DIR}"

# Make sure we don't inherit weird Node/Electron modes
unset NODE_OPTIONS || true
unset ELECTRON_RUN_AS_NODE || true

# === ANTIGRAVITY DEBUGGING INTEGRATION ===
# Comprehensive telemetry, tracing, and logging based on deobfuscated patterns

# Core debugging flags
export AG_DEBUG_MODE="${AG_DEBUG_MODE:-1}"                    # Enable all debugging
export AG_VERBOSE="${AG_VERBOSE:-1}"                          # Verbose logging
export AG_TRACE_ENABLED="${AG_TRACE_ENABLED:-1}"              # Error trace capture

# Telemetry & metrics (from CortexConfig.record_telemetry)
export AG_RECORD_TELEMETRY="${AG_RECORD_TELEMETRY:-1}"        # Enable telemetry collection
export AG_TELEMETRY_FILE="${AG_ROOT}/telemetry.jsonl"         # JSONL stream of events
export AG_MODEL_USAGE_LOG="${AG_ROOT}/model_usage.log"        # Token/cost tracking

# Output capture (from CortexStepRunCommand.raw_debug_output)
export AG_RAW_OUTPUT_LOG="${AG_ROOT}/raw_output.log"          # All command output
export AG_COMMAND_LOG="${AG_ROOT}/commands.jsonl"             # Structured command log

# Error handling (from CortexErrorDetails)
export AG_ERROR_TRACE_FILE="${AG_ROOT}/error_trace.jsonl"     # Full error traces
export AG_ERROR_LOG="${AG_ROOT}/errors.log"                   # Human-readable errors
export AG_STACKTRACE_LOG="${AG_ROOT}/stacktraces.log"         # Stack traces

# Timing & performance (from ChatModelMetadata timing fields)
export AG_TIMING_LOG="${AG_ROOT}/timing.jsonl"                # Request/response timing
export AG_LATENCY_LOG="${AG_ROOT}/latency.log"                # time_to_first_token, etc.

# Debug info dumps (from debug_info fields in protos)
export AG_DEBUG_INFO_DIR="${AG_ROOT}/debug_info"              # Per-step debug dumps
export AG_PLAN_DEBUG_DIR="${AG_ROOT}/plan_debug"              # Plan/research debug

# Product event logging (from logProductEvent calls)
export AG_PRODUCT_EVENTS="${AG_ROOT}/product_events.jsonl"    # User action analytics

# Shell integration debugging
export AG_SHELL_INTEGRATION_LOG="${AG_ROOT}/shell_integration.log"
export AG_OSC_SEQUENCES_LOG="${AG_ROOT}/osc_sequences.log"    # OSC 133/633/1337 tracking

# Create debug directories
mkdir -p "${AG_DEBUG_INFO_DIR}" "${AG_PLAN_DEBUG_DIR}"

# Export to child processes (terminals)
export AG_SESSION_PARENT="antigravity-launch-$$"
export AG_LAUNCH_TIMESTAMP="$(date +%s)"

# Display environment (with debug status)
echo ">>> [LAUNCHER] REAL_HOME:      ${REAL_HOME}"
echo ">>> [LAUNCHER] USER_DATA_DIR:  ${USER_DATA_DIR}"
echo ">>> [LAUNCHER] EXTENSIONS_DIR: ${EXTENSIONS_DIR}"
echo ">>> [LAUNCHER] AG_DEBUG_MODE:  ${AG_DEBUG_MODE}"
echo ">>> [LAUNCHER] AG_TELEMETRY:   ${AG_TELEMETRY_FILE}"
echo ">>> [LAUNCHER] AG_ERRORS:      ${AG_ERROR_TRACE_FILE}"

# -----------------------------------------------------------------------------
# 2. GPU / platform flags (kept conservative for stability)
# -----------------------------------------------------------------------------
GPU_FLAGS=(
  --disable-gpu --enable-unsafe-swiftshader
)

PLATFORM_FLAGS=()
# If you want to force X11 even on Wayland, leave PLATFORM_FLAGS empty.

echo ">>> [LAUNCHER] GPU flags:      ${GPU_FLAGS[*]:-<none>}"
echo ">>> [LAUNCHER] Platform flags: ${PLATFORM_FLAGS[*]:-<none>}"

# -----------------------------------------------------------------------------
# 3. Start Live Debug Feed (background)
# -----------------------------------------------------------------------------
# Resolve true path of this script to handle symlinks
resolve_source() {
  local src="$1"
  local dir
  while [ -h "$src" ]; do
    dir="$( cd -P "$( dirname "$src" )" >/dev/null 2>&1 && pwd )"
    src="$( readlink "$src" )"
    [[ $src != /* ]] && src="$dir/$src"
  done
  echo "$src"
}

REAL_SOURCE="$(resolve_source "${BASH_SOURCE[0]}")"
DIR="$( cd -P "$( dirname "$REAL_SOURCE" )" >/dev/null 2>&1 && pwd )"

if [[ "${AG_DEBUG_MODE:-1}" == "1" ]]; then
  echo ">>> [LAUNCHER] Starting live debug feed..."
  
  # Start feed in background, output to launcher terminal
  "${DIR}/../../bin/ag-live-feed" &
  AG_FEED_PID=$!
  
  # Start CDP monitor (waits for Antigravity to start)
  (
    sleep 5  # Wait for Antigravity to start
    "${DIR}/../../bin/ag-cdp-monitor" 2>&1 | while read -r line; do
      echo "[CDP] $line"
    done
  ) &
  AG_CDP_PID=$!
  
  # Kill both feeds when launcher exits
  trap 'kill $AG_FEED_PID $AG_CDP_PID 2>/dev/null || true' EXIT
fi

# -----------------------------------------------------------------------------
# 4. Finally exec Antigravity (with CDP debugging)
# -----------------------------------------------------------------------------
exec "$TARGET_BINARY" \
  --user-data-dir "${USER_DATA_DIR}" \
  --extensions-dir "${EXTENSIONS_DIR}" \
  --remote-debugging-port=9222 \
  "${GPU_FLAGS[@]}" \
  "${PLATFORM_FLAGS[@]}" \
  "$@"
