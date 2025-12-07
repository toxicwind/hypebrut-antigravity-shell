#!/usr/bin/env bash
# =============================================================================
# LLM-Friendly Command Wrappers - EXPERIMENTAL
# =============================================================================
# Intercepts common commands and converts output to JSON
# =============================================================================

# ls wrapper - converts to JSON array of files
ls() {
  local real_ls="/usr/bin/ls"
  
  # If AG_JSON_OUTPUT is enabled, convert to JSON
  if [[ "${AG_JSON_OUTPUT:-0}" == "1" ]]; then
    local output
    output=$("$real_ls" "$@" 2>&1)
    local ec=$?
    
    # Convert output to JSON array
    echo "$output" | jq -R -s -c 'split("\n") | map(select(length > 0)) | {type:"ls",files:.}'
    return $ec
  else
    # Normal ls
    "$real_ls" "$@"
  fi
}

# cat wrapper - converts to JSON with content
cat() {
  local real_cat="/usr/bin/cat"
  
  if [[ "${AG_JSON_OUTPUT:-0}" == "1" ]]; then
    local file="$1"
    local content
    content=$("$real_cat" "$@" 2>&1)
    local ec=$?
    
    # Output as JSON
    jq -n -c --arg file "$file" --arg content "$content" \
      '{type:"cat",file:$file,content:$content}'
    return $ec
  else
    "$real_cat" "$@"
  fi
}

# pwd wrapper - JSON with path
pwd() {
  local real_pwd="/usr/bin/pwd"
  
  if [[ "${AG_JSON_OUTPUT:-0}" == "1" ]]; then
    local path
    path=$("$real_pwd" "$@")
    echo "{\"type\":\"pwd\",\"path\":\"$path\"}"
  else
    "$real_pwd" "$@"
  fi
}

# grep wrapper - JSON array of matches
grep() {
  local real_grep="/usr/bin/grep"
  
  if [[ "${AG_JSON_OUTPUT:-0}" == "1" ]]; then
    local output
    output=$("$real_grep" "$@" 2>&1)
    local ec=$?
    
    echo "$output" | jq -R -s -c 'split("\n") | map(select(length > 0)) | {type:"grep",matches:.}'
    return $ec
  else
    "$real_grep" "$@"
  fi
}

# find wrapper - JSON array of paths
find() {
  local real_find="/usr/bin/find"
  
  if [[ "${AG_JSON_OUTPUT:-0}" == "1" ]]; then
    local output
    output=$("$real_find" "$@" 2>&1)
    local ec=$?
    
    echo "$output" | jq -R -s -c 'split("\n") | map(select(length > 0)) | {type:"find",paths:.}'
    return $ec
  else
    "$real_find" "$@"
  fi
}

# Export functions
export -f ls cat pwd grep find
