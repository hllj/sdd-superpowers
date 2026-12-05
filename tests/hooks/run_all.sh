#!/usr/bin/env bash
# Runs every test file and the skill lint. Each counts as one file in the total.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TOTAL_PASS=0; TOTAL_FAIL=0
FAILED=()

# run_one <label> <command…>: runs the command, counts the file, remembers failures.
run_one() {
  local label="$1" exit_code=0; shift
  echo "=== ${label} ==="
  "$@" || exit_code=$?
  if [[ ${exit_code} -eq 0 ]]; then TOTAL_PASS=$((TOTAL_PASS + 1)); else TOTAL_FAIL=$((TOTAL_FAIL + 1)); FAILED+=("${label}"); fi
  echo ""
}

shopt -s nullglob
for test_file in "$SCRIPT_DIR"/test_*.sh "$ROOT"/tests/cli/test_*.sh "$ROOT"/tests/test_structure.sh; do
  run_one "$(basename "$test_file")" bash "$test_file"
done
run_one "sdd lint skills" "$ROOT/bin/sdd" lint skills

echo "=== TOTAL: $TOTAL_PASS files passed, $TOTAL_FAIL files failed ==="
if [[ ${#FAILED[@]} -gt 0 ]]; then printf 'FAILED: %s\n' "${FAILED[@]}"; fi
[[ "$TOTAL_FAIL" -eq 0 ]]
