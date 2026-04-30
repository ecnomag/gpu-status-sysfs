# shellcheck shell=bash

# Shared helpers for gpu-status. Sourced by bin/gpu-status and by tests.

gpu_status_version="0.1.0"

gpu_config_path() {
  if [ -n "${GPU_STATUS_CONFIG:-}" ]; then
    printf '%s\n' "$GPU_STATUS_CONFIG"
    return 0
  fi
  printf '%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/gpu-status/config.json"
}

# Print one flat key from a JSON object file. Values are strings or bare
# numbers on a single line, which is all this configuration shape needs.
gpu_config_get() {
  local key=$1
  local file=$2
  local line value
  [ -r "$file" ] || return 1
  line=$(grep -m1 "\"$key\"" "$file" 2>/dev/null) || return 1
  value=${line#*:}
  value=${value%%,*}
  value=${value%'}'}
  value=${value%"${value##*[![:space:]]}"}
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%\"}
  value=${value#\"}
  [ -n "$value" ] || return 1
  printf '%s\n' "$value"
}

gpu_cards() {
  local root=$1
  local card
  [ -d "$root" ] || return 0
  for card in "$root"/card[0-9]*; do
    [ -d "$card/device" ] || continue
    printf '%s\n' "$card"
  done
}

gpu_read_uint() {
  local file=$1
  local raw
  [ -r "$file" ] || return 1
  raw=$(tr -cd '0-9' <"$file")
  [ -n "$raw" ] || return 1
  printf '%s\n' "$raw"
}

gpu_temp_file() {
  local card=$1
  local candidate
  for candidate in "$card"/device/hwmon/hwmon*/temp1_input; do
    if [ -r "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

gpu_percent() {
  local used=$1
  local total=$2
  if [ "$total" -le 0 ]; then
    printf '0\n'
    return 0
  fi
  printf '%s\n' "$((used * 100 / total))"
}

gpu_classify() {
  local percent=$1
  local temp_c=$2
  local mem_warn=$3
  local temp_warn=$4
  if [ "$percent" -ge "$mem_warn" ]; then
    printf 'warn\n'
    return 0
  fi
  if [ -n "$temp_c" ] && [ "$temp_c" -ge "$temp_warn" ]; then
    printf 'warn\n'
    return 0
  fi
  printf 'ok\n'
}
