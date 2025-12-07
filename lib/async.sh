#!/usr/bin/env bash
# =============================================================================
# async.bash - Asynchronous command handling
# =============================================================================

# ---------------------------------------------------------------------------
# Async Support
# ---------------------------------------------------------------------------
ag_async() {
  local wait_ms=$1
  shift
  local cmd_id
  cmd_id="ag-async-$(date +%s%N 2>/dev/null || echo $$)-$$"
  local cmd_log="${AG_ASYNC_LOG_DIR}/${cmd_id}.log"
  
  if command -v bc > /dev/null 2>&1; then
    local wait_sec
    wait_sec="$(echo "scale=3; $wait_ms/1000" | bc)"
    (
      trap '' SIGPIPE SIGHUP
      # sleep "$wait_sec" 2>/dev/null
      {
        exec 0</dev/null 1>"$cmd_log" 2>&1
        echo "[ASYNC_START] $cmd_id $(date -Ins 2>/dev/null || date)"
        "$@"
        local ec=$?
        echo "[ASYNC_END] $cmd_id exit=$ec $(date -Ins 2>/dev/null || date)"
        exit $ec
      } &
    ) &
    disown 2>/dev/null || true
  else
    (
      trap '' SIGPIPE SIGHUP
      # sleep 0.5
      {
        exec 0</dev/null 1>"$cmd_log" 2>&1
        echo "[ASYNC_START] $cmd_id $(date)"
        "$@"
        local ec=$?
        echo "[ASYNC_END] $cmd_id exit=$ec $(date)"
        exit $ec
      } &
    ) &
    disown 2>/dev/null || true
  fi
  echo "$cmd_id"
}

ag_async_status() {
  local cmd_id="$1"
  local cmd_log="${AG_ASYNC_LOG_DIR}/${cmd_id}.log"
  if [[ ! -f "$cmd_log" ]]; then
    echo "UNKNOWN: Log file not found"
    return 1
  fi
  if grep -q "\[ASYNC_END\]" "$cmd_log" 2>/dev/null; then
    local exit_code
    exit_code="$(grep "\[ASYNC_END\]" "$cmd_log" | sed -n 's/.*exit=\([0-9]*\).*/\1/p')"
    echo "COMPLETED: exit=$exit_code"
    cat "$cmd_log"
    return 0
  elif grep -q "\[ASYNC_START\]" "$cmd_log" 2>/dev/null; then
    echo "RUNNING"
    cat "$cmd_log"
    return 0
  else
    echo "PENDING"
    return 0
  fi
}

ag_async_list() {
  local count=0
  if [[ -d "$AG_ASYNC_LOG_DIR" ]]; then
    for log in "$AG_ASYNC_LOG_DIR"/ag-async-*.log; do
      if [[ -f "$log" ]]; then
        local cmd_id
        cmd_id="$(basename "$log" .log)"
        printf "%-40s " "$cmd_id"
        ag_async_status "$cmd_id" | head -n 1
        ((count++)) || true
      fi
    done
  fi
  echo "Total async jobs: $count"
}
