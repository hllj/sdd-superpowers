#!/usr/bin/env bash
set -uo pipefail  # intentionally omits -e: tests call commands that return non-zero
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

LIB="$(cd "$SCRIPT_DIR/../.." && pwd)/scripts/hooks/lib/detect-active-spec.sh"

echo "--- test_lib.sh: detect-active-spec.sh ---"

TMP=$(mktemp -d)
mkdir -p "$TMP/docs/specs/001-test-feature"
mkdir -p "$TMP/docs/specs/002-another-feature"
touch "$TMP/docs/specs/001-test-feature/spec.md"
touch "$TMP/docs/specs/002-another-feature/spec.md"

source "$LIB"

# T1: SDD project detected when docs/specs exists
detect_sdd_project "$TMP"
assert_exit_zero $? "detect_sdd_project: returns 0 when docs/specs exists"

# T2: Not SDD project when docs/specs missing
TMP_NOSDD=$(mktemp -d)
detect_sdd_project "$TMP_NOSDD"
assert_exit_nonzero $? "detect_sdd_project: returns non-zero when docs/specs missing"

# T3: Active spec matched by branch name NNN prefix
RESULT=$(cd "$TMP" && git() { echo "001-test-feature"; }; export -f git; \
         CWD="$TMP" detect_active_spec "$TMP")
assert_contains "$RESULT" "001-test-feature" "detect_active_spec: matches branch NNN prefix to spec dir"

# T4: Fallback to most recently modified spec dir
touch -t 202001010000 "$TMP/docs/specs/001-test-feature/spec.md"
touch -t 202501010000 "$TMP/docs/specs/002-another-feature/spec.md"
RESULT=$(CWD="$TMP" detect_active_spec "$TMP")
assert_contains "$RESULT" "002-another-feature" "detect_active_spec: fallback returns most recently modified spec dir"

# T5: Empty when no spec dirs exist
TMP_EMPTY=$(mktemp -d)
mkdir -p "$TMP_EMPTY/docs/specs"
RESULT=$(CWD="$TMP_EMPTY" detect_active_spec "$TMP_EMPTY")
assert_empty "$RESULT" "detect_active_spec: returns empty when no spec dirs"

# T6: detect_active_spec returns empty when docs/specs dir does not exist
RESULT=$(CWD="$TMP_NOSDD" detect_active_spec "$TMP_NOSDD")
assert_empty "$RESULT" "detect_active_spec: returns empty when docs/specs dir missing"

# T7: spec_dir_for_branch resolves branch names to spec dirs literally
mkdir -p "$TMP/docs/specs/030-x"
RESULT=$(spec_dir_for_branch "$TMP" "030-x")
assert_eq "$RESULT" "$TMP/docs/specs/030-x" "spec_dir_for_branch: plain branch resolves to spec dir"
RESULT=$(spec_dir_for_branch "$TMP" "origin/030-x")
assert_eq "$RESULT" "$TMP/docs/specs/030-x" "spec_dir_for_branch: remote-prefixed branch resolves to spec dir"
RESULT=$(spec_dir_for_branch "$TMP" "chore")
assert_empty "$RESULT" "spec_dir_for_branch: non-numeric branch returns empty"
RESULT=$(spec_dir_for_branch "$TMP" "030-x;touch $TMP/pwned")
[[ -e "$TMP/pwned" ]] && PWNED=executed || PWNED=safe
assert_eq "$PWNED" "safe" "spec_dir_for_branch: metacharacters in branch never executed"

rm -rf "$TMP" "$TMP_NOSDD" "$TMP_EMPTY"
summarize
