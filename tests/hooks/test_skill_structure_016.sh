#!/usr/bin/env bash
# tests/hooks/test_skill_structure_016.sh — plan-template fence check in tests/016
set -uo pipefail  # intentionally omits -e: the lint exits non-zero on purpose
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LINT="$ROOT/tests/016-verify-skill-structure.sh"
FIX="$SCRIPT_DIR/fixtures/plan_template_fence_outside_wave0.md"

echo "--- test_skill_structure_016.sh ---"

OUT=$(cd "$ROOT" && SDD_PLAN_TEMPLATE="$FIX" bash "$LINT" 2>&1); CODE=$?
assert_exit_nonzero "$CODE" "016: fence outside Wave 0 fails the lint"
assert_contains "$OUT" "outside Wave 0" "016: failure message names 'outside Wave 0'"

OUT=$(cd "$ROOT" && SDD_PLAN_TEMPLATE="$ROOT/does-not-exist.md" bash "$LINT" 2>&1); CODE=$?
assert_exit_zero "$CODE" "016: absent plan template is skipped (lint still passes)"
assert_empty "$(echo "$OUT" | grep 'outside Wave 0')" "016: absent plan template reports nothing"

OUT=$(cd "$ROOT" && env -u SDD_PLAN_TEMPLATE bash "$LINT" 2>&1); CODE=$?
assert_exit_zero "$CODE" "016: default template passes the lint"

summarize
