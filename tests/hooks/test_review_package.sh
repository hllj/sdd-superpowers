#!/usr/bin/env bash
# tests/hooks/test_review_package.sh
set -uo pipefail  # intentionally omits -e: script may be absent before T3
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/scripts/review-package.sh"

echo "--- test_review_package.sh ---"

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
g() { git -C "$TMP" -c user.email=t@t -c user.name=t "$@"; }
g init -q -b master; g commit -q --allow-empty -m base
BASE=$(g rev-parse HEAD)
SPEC="$TMP/docs/specs/030-feat"; mkdir -p "$SPEC"
printf '# Spec\n\n- [ ] **AC-1.1** Given x When y Then z\n' > "$SPEC/spec.md"
printf '# Plan\n\n## Review Focus\n\n1. empty input\n' > "$SPEC/plan.md"
printf '# SDD ledger — plan: plan.md\nRuling: chose A — simpler — rework\n' > "$SPEC/ledger.md"
echo 'echo hi' > "$TMP/a.sh"; g add -A; g commit -q -m feat
HEAD_SHA=$(g rev-parse HEAD)
printf 'branches 9/10\n' > "$TMP/cov.txt"

OUT=$(cd "$TMP" && bash "$SCRIPT" "$SPEC" "$BASE" "$HEAD_SHA" "$TMP/cov.txt" 2>/dev/null); CODE=$?
assert_eq "$CODE" "0" "AC-6.1: exits 0 on valid range"
PKG="$OUT"
[[ -f "$PKG" ]] && assert_eq yes yes "AC-6.1: prints path of written package" || assert_eq none file "AC-6.1: prints path of written package"
C=$(cat "$PKG" 2>/dev/null)
assert_contains "$C" "a.sh"          "AC-6.1: package contains diff"
assert_contains "$C" "AC-1.1"        "AC-6.1: package contains spec"
assert_contains "$C" "Review Focus"  "AC-6.1: package contains Review Focus"
assert_contains "$C" "Ruling: chose A" "AC-6.1: package contains ledger rulings"
assert_contains "$C" "branches 9/10" "AC-6.1: package contains coverage output"

# RF-3: rerun overwrites
(cd "$TMP" && bash "$SCRIPT" "$SPEC" "$BASE" "$HEAD_SHA" "$TMP/cov.txt" >/dev/null 2>&1)
assert_eq "$(grep -c 'Ruling: chose A' "$PKG" 2>/dev/null)" "1" "RF-3: rerun overwrites, not appends"

# Bounded: no plan.md
mv "$SPEC/plan.md" "$TMP/plan.bak"
C=$(cd "$TMP" && cat "$(bash "$SCRIPT" "$SPEC" "$BASE" "$HEAD_SHA" 2>/dev/null)" 2>/dev/null)
assert_contains "$C" "bounded" "AC-6.1: bounded package notes mini-spec ACs replace plan"

# AC-6.2: empty range
rm -f "$(g rev-parse --absolute-git-dir)"/sdd-review-package-*
(cd "$TMP" && bash "$SCRIPT" "$SPEC" "$HEAD_SHA" "$HEAD_SHA" >/dev/null 2>&1); CODE=$?
assert_exit_nonzero "$CODE" "AC-6.2: empty range rejected"
assert_empty "$(find "$TMP/.git" -maxdepth 1 -name 'sdd-review-package-*')" "AC-6.2: no package written"

# AC-6.3: non-descendant head
g checkout -q -b side "$BASE"; g commit -q --allow-empty -m side
SIDE=$(g rev-parse HEAD)
(cd "$TMP" && bash "$SCRIPT" "$SPEC" "$HEAD_SHA" "$SIDE" >/dev/null 2>&1); CODE=$?
assert_exit_nonzero "$CODE" "AC-6.3: non-descendant range rejected"

summarize
