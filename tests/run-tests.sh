#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp_root=$(mktemp -d)
trap 'rm -rf "$tmp_root"' EXIT

failures=0
checks=0

pass() {
  checks=$((checks + 1))
}

fail() {
  checks=$((checks + 1))
  failures=$((failures + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

expect_contains() {
  local label=$1
  local needle=$2
  local haystack=$3
  case "$haystack" in
    *"$needle"*) pass ;;
    *) fail "$label" ;;
  esac
}

make_card() {
  local root=$1
  local used=$2
  local total=$3
  local temp=$4
  local dir="$root/card0/device"
  mkdir -p "$dir/hwmon/hwmon0"
  printf '%s\n' "$used" >"$dir/mem_info_vram_used"
  printf '%s\n' "$total" >"$dir/mem_info_vram_total"
  printf '%s\n' "$temp" >"$dir/hwmon/hwmon0/temp1_input"
}

write_config() {
  local path=$1
  local root=$2
  cat >"$path" <<JSON
{
  "sysfs_root": "$root",
  "memory_used_file": "mem_info_vram_used",
  "memory_total_file": "mem_info_vram_total",
  "memory_warn_percent": 90,
  "temperature_warn_c": 85,
  "temperature_divisor": 1000
}
JSON
}

fixture="$tmp_root/sys"
make_card "$fixture" 1000000 4000000 45000
write_config "$tmp_root/config.json" "$fixture"

out=$("$repo_root/bin/gpu-status" --config "$tmp_root/config.json")
expect_contains "text row names the card" "card0" "$out"
expect_contains "text row shows percent" "25%" "$out"
expect_contains "text row shows temperature" "45C" "$out"
expect_contains "text row reports ok" "ok" "$out"

json_out=$("$repo_root/bin/gpu-status" --config "$tmp_root/config.json" --json)
expect_contains "json names the tool" '"tool":"gpu-status"' "$json_out"
expect_contains "json names the card" '"card":"card0"' "$json_out"

hot="$tmp_root/hot"
make_card "$hot" 3900000 4000000 91000
write_config "$tmp_root/hot.json" "$hot"

if "$repo_root/bin/gpu-status" --config "$tmp_root/hot.json" --strict >/dev/null; then
  fail "strict mode should exit 1 on a hot card"
else
  pass
fi

empty="$tmp_root/empty"
mkdir -p "$empty"
write_config "$tmp_root/empty.json" "$empty"
if "$repo_root/bin/gpu-status" --config "$tmp_root/empty.json" >/dev/null 2>&1; then
  fail "missing cards should exit 3"
else
  pass
fi

for case_file in "$repo_root"/tests/cases/*.sh; do
  [ -e "$case_file" ] || continue
  if bash "$case_file" >/dev/null; then
    pass
  else
    fail "case $(basename -- "$case_file")"
  fi
done

if [ "$failures" -gt 0 ]; then
  printf '%d of %d checks failed\n' "$failures" "$checks" >&2
  exit 1
fi

printf 'all %d checks passed\n' "$checks"
