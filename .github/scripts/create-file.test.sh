#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_FILE="$SCRIPT_DIR/create-file.sh"

# Load only the format_tags() function from create-file.sh so we can unit test
# it without running the script's main body (hugo/sed side effects).
eval "$(sed -n '/^format_tags()/,/^}/p' "$SOURCE_FILE")"

fail_count=0

run_test() {
  local input="$1"
  local expected="$2"

  local out
  out="$(format_tags "$input")"

  if [ "$out" = "$expected" ]; then
    printf "[PASS] format_tags('%s') -> %s\n" "$input" "$out"
  else
    printf "[FAIL] format_tags('%s')\n  expected: %s\n  got:      %s\n" "$input" "$expected" "$out"
    fail_count=$((fail_count+1))
  fi
}

# No items
run_test "" "[]"
run_test "   " "[]"
run_test "," "[]"

# One item
run_test "rust" '["rust"]'
run_test " rust " '["rust"]'
run_test "  rust  " '["rust"]'

# Multiple items
run_test "a,b,c" '["a", "b", "c"]'
run_test "a, b, c" '["a", "b", "c"]'
run_test " a , b , c " '["a", "b", "c"]'
run_test "x,y,z,w" '["x", "y", "z", "w"]'

# Trailing commas
run_test "a,b," '["a", "b"]'
run_test "a, b, " '["a", "b"]'
run_test "rust, go, " '["rust", "go"]'

# Whitespace combinations
run_test "a ,b" '["a", "b"]'
run_test " a,b " '["a", "b"]'
run_test "a,  b" '["a", "b"]'
run_test "a,,b" '["a", "b"]'
run_test " a ,  b , c " '["a", "b", "c"]'

if [ "$fail_count" -gt 0 ]; then
  echo "\n$fail_count test(s) failed"
  exit 1
else
  echo "All tests passed"
  exit 0
fi
