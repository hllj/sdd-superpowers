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
         active_spec_strict "$TMP")
assert_contains "$RESULT" "001-test-feature" "active_spec_strict: matches branch NNN prefix to spec dir"

# T4: no mtime fallback: a branch without a number has no active spec
RESULT=$(cd "$TMP" && git() { echo "master"; }; export -f git; \
         active_spec_strict "$TMP")
assert_empty "$RESULT" "active_spec_strict: unnumbered branch has no active spec"

TMP_EMPTY=$(mktemp -d)
mkdir -p "$TMP_EMPTY/docs/specs"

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
# prefixed branch conventions offered by sdd-init
gg branch feat/030-x 030-x; gg branch feat/ABC-12-x 030-x; gg branch feat/ABC-12-other 030-x
assert_eq "$(spec_dir_for_source "$TMP_G" "feat/030-x")" "docs/specs/030-x" "spec_dir_for_source: feat/NNN-slug resolves"
assert_eq "$(spec_dir_for_source "$TMP_G" "feat/ABC-12-x")" "docs/specs/030-x" "spec_dir_for_source: feat/TICKET-slug resolves by slug"
assert_empty "$(spec_dir_for_source "$TMP_G" "feat/ABC-12-other")" "spec_dir_for_source: ticket branch with no such slug is empty"
for b in 030-x feat/030-x feat/ABC-12-x; do
  gg checkout -q "$b"
  assert_eq "$(active_spec_strict "$TMP_G")" "$TMP_G/docs/specs/030-x" "active_spec_strict: $b"
done
gg checkout -q feat/ABC-12-other
assert_empty "$(active_spec_strict "$TMP_G")" "active_spec_strict: unknown ticket slug is empty"
gg checkout -q master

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
