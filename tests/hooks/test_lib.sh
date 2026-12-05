#!/usr/bin/env bash
set -uo pipefail  # intentionally omits -e: tests call commands that return non-zero
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

LIB="$(cd "$SCRIPT_DIR/../.." && pwd)/scripts/lib/detect-active-spec.sh"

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

# T4: Fallback to most recently modified spec dir. Set the DIRECTORY mtimes (what the fallback reads) and
# check both directions, so the result cannot come from find's filesystem-dependent order.
touch -t 202001010000 "$TMP/docs/specs/001-test-feature"
touch -t 202501010000 "$TMP/docs/specs/002-another-feature"
RESULT=$(CWD="$TMP" detect_active_spec "$TMP")
assert_contains "$RESULT" "002-another-feature" "detect_active_spec: fallback returns most recently modified spec dir"
touch -t 202601010000 "$TMP/docs/specs/001-test-feature"
RESULT=$(CWD="$TMP" detect_active_spec "$TMP")
assert_contains "$RESULT" "001-test-feature" "detect_active_spec: fallback follows mtime, not listing order"

# T5: Empty when no spec dirs exist
TMP_EMPTY=$(mktemp -d)
mkdir -p "$TMP_EMPTY/docs/specs"
RESULT=$(CWD="$TMP_EMPTY" detect_active_spec "$TMP_EMPTY")
assert_empty "$RESULT" "detect_active_spec: returns empty when no spec dirs"

# T6: detect_active_spec returns empty when docs/specs dir does not exist
RESULT=$(CWD="$TMP_NOSDD" detect_active_spec "$TMP_NOSDD")
assert_empty "$RESULT" "detect_active_spec: returns empty when docs/specs dir missing"

# T7: spec_dir_for_source resolves from the SOURCE commit's tree, literally
TMP_G=$(mktemp -d)
trap 'rm -rf "$TMP" "$TMP_NOSDD" "$TMP_EMPTY" "$TMP_G"' EXIT
gg() { git -C "$TMP_G" -c user.email=t@t -c user.name=t "$@"; }
gg init -q -b master; mkdir -p "$TMP_G/docs/specs"; touch "$TMP_G/docs/specs/.keep"
gg add -A; gg commit -q -m init
gg checkout -q -b 030-x; mkdir -p "$TMP_G/docs/specs/030-x"; touch "$TMP_G/docs/specs/030-x/spec.md"
gg add -A; gg commit -q -m spec; gg checkout -q master
gg update-ref refs/remotes/origin/030-x 030-x
RESULT=$(spec_dir_for_source "$TMP_G" "030-x")
assert_eq "$RESULT" "docs/specs/030-x" "spec_dir_for_source: plain branch resolves from source tree (absent on master)"
RESULT=$(spec_dir_for_source "$TMP_G" "origin/030-x")
assert_eq "$RESULT" "docs/specs/030-x" "spec_dir_for_source: remote-prefixed ref resolves to spec dir"
RESULT=$(spec_dir_for_source "$TMP_G" "chore")
assert_empty "$RESULT" "spec_dir_for_source: non-numeric ref returns empty"
RESULT=$(spec_dir_for_source "$TMP_G" "-030-x")
assert_empty "$RESULT" "spec_dir_for_source: ref starting with - returns empty"
RESULT=$(spec_dir_for_source "$TMP_G" "031-nothing")
assert_empty "$RESULT" "spec_dir_for_source: unresolvable ref returns empty"
gg branch 040-nomatch master
RESULT=$(spec_dir_for_source "$TMP_G" "040-nomatch")
assert_empty "$RESULT" "spec_dir_for_source: glob matches nothing returns empty"
RESULT=$(spec_dir_for_source "$TMP_NOSDD" "030-x")
assert_empty "$RESULT" "spec_dir_for_source: specs dir missing / non-git returns empty"
RESULT=$(spec_dir_for_source "$TMP_G" "030-x;touch $TMP_G/pwned")
[[ -e "$TMP_G/pwned" ]] && PWNED=executed || PWNED=safe
assert_eq "$PWNED" "safe" "spec_dir_for_source: metacharacters in ref never executed"

summarize
