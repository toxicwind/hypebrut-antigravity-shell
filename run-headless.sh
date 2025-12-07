#!/usr/bin/env bash
# =============================================================================
# antigravity-launcher.sh - Entrypoint launcher
# =============================================================================
# Launches bash with the init file for command interception
# =============================================================================

set -euo pipefail

SHELL_BIN="/usr/bin/bash"
STDBUF_BIN="/usr/bin/stdbuf"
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
INIT_FILE="$DIR/init.sh"

# Self-healing permissions
if [[ ! -x "$0" ]]; then
  chmod +x "$0"
fi

if [[ ! -x "$SHELL_BIN" ]]; then
  echo "FATAL: $SHELL_BIN not found" >&2
  exit 1
fi

# Export BASH_ENV so non-interactive shells also source the init file
export BASH_ENV="$INIT_FILE"

# Launch bash with init file
if [[ -x "$STDBUF_BIN" ]]; then
  exec "$STDBUF_BIN" -i0 -oL -eL "$SHELL_BIN" --noprofile --norc --init-file "$INIT_FILE" "$@"
else
  exec "$SHELL_BIN" --noprofile --norc --init-file "$INIT_FILE" "$@"
fi
