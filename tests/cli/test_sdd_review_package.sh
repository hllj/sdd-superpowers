#!/usr/bin/env bash
# tests/cli/test_sdd_review_package.sh — `sdd review-package` (spec 032 T4); cases moved from tests/hooks/test_review_package.sh
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/bin/sdd"

echo "--- test_sdd_review_package.sh ---"

TMP=$(mktemp -d); TMP_OUT=$(mktemp -d); trap 'rm -rf "$TMP" "$TMP_OUT"' EXIT
g() { git -C "$TMP" -c user.email=t@t -c user.name=t "$@"; }
g init -q -b master; g commit -q --allow-empty -m base
BASE=$(g rev-parse HEAD)
SPEC="$TMP/docs/specs/030-feat"; mkdir -p "$SPEC"
printf '# Spec\n\n- [ ] **AC-1.1** Given x When y Then z\n' > "$SPEC/spec.md"
printf '# Plan\n\n## Review Focus\n\n1. empty input\n' > "$SPEC/plan.md"
printf '# SDD progress — spec: docs/specs/030-feat/\nRuling: chose A — simpler — rework\n' > "$SPEC/progress.md"
echo 'echo hi' > "$TMP/a.sh"; g add -A; g commit -q -m feat
HEAD_SHA=$(g rev-parse HEAD)
printf 'branches 9/10\n' > "$TMP/cov.txt"

OUT=$(cd "$TMP" && "$SCRIPT" review-package "$SPEC" "$BASE" "$HEAD_SHA" "$TMP/cov.txt" 2>/dev/null); CODE=$?
assert_eq "$CODE" "0" "AC-6.1: exits 0 on valid range"
PKG="$OUT"
[[ -f "$PKG" ]] && assert_eq yes yes "AC-6.1: prints path of written package" || assert_eq none file "AC-6.1: prints path of written package"
C=$(cat "$PKG" 2>/dev/null)
assert_contains "$C" "a.sh"          "AC-6.1: package contains diff"
assert_contains "$C" "AC-1.1"        "AC-6.1: package contains spec"
assert_contains "$C" "Review Focus"  "AC-6.1: package contains Review Focus"
assert_contains "$(echo "$C" | sed -n '/^## Rulings/,/^## Coverage/p')" "Ruling: chose A" "AC-2.4: progress rulings listed in ## Rulings"
assert_contains "$C" "branches 9/10" "AC-6.1: package contains coverage output"

# RF-3: rerun overwrites
(cd "$TMP" && "$SCRIPT" review-package "$SPEC" "$BASE" "$HEAD_SHA" "$TMP/cov.txt" >/dev/null 2>&1)
assert_eq "$(grep -c 'Ruling: chose A' "$PKG" 2>/dev/null)" "1" "RF-3: rerun overwrites, not appends"

# Bounded: no plan.md
mv "$SPEC/plan.md" "$TMP/plan.bak"
C=$(cd "$TMP" && cat "$("$SCRIPT" review-package "$SPEC" "$BASE" "$HEAD_SHA" 2>/dev/null)" 2>/dev/null)
assert_contains "$C" "bounded" "AC-6.1: bounded package notes mini-spec ACs replace plan"

# 033 AC-3.2: "-" means there is no spec
OUT=$(cd "$TMP" && "$SCRIPT" review-package - "$BASE" "$HEAD_SHA" 2>/dev/null); CODE=$?
assert_eq "$CODE" "0" "033 AC-3.2: exits 0 with no spec"
C=$(cat "$OUT" 2>/dev/null)
assert_contains "$C" "a.sh" "033 AC-3.2: package contains the diff"
for h in Spec Plan "Review Focus"; do
  assert_eq "$(awk -v h="## $h" '$0==h{f=1;next} f&&NF{print;exit}' <<< "$C")" "not provided" "033 AC-3.2: ## $h is not provided"
done

# AC-6.2: empty range
rm -f "$(g rev-parse --absolute-git-dir)"/sdd-review-package-*
(cd "$TMP" && "$SCRIPT" review-package "$SPEC" "$HEAD_SHA" "$HEAD_SHA" >/dev/null 2>&1); CODE=$?
assert_exit_nonzero "$CODE" "AC-6.2: empty range rejected"
assert_empty "$(find "$TMP/.git" -maxdepth 1 -name 'sdd-review-package-*')" "AC-6.2: no package written"

# I9: run from a subdirectory; diff must cover the whole repo, not just cwd
mkdir -p "$TMP/sub/deep" "$TMP/other"
echo one > "$TMP/sub/deep/in-sub.txt"; echo two > "$TMP/other/outside-cwd.txt"
g add -A; g commit -q -m "two dirs"
SUB_HEAD=$(g rev-parse HEAD)
C=$(cd "$TMP/sub/deep" && cat "$("$SCRIPT" review-package "$SPEC" "$HEAD_SHA" "$SUB_HEAD" 2>/dev/null)" 2>/dev/null)
assert_contains "$C" "in-sub.txt"      "I9: subdirectory run includes files under cwd"
assert_contains "$C" "outside-cwd.txt" "I9: subdirectory run includes files outside cwd"
assert_eq "$(echo "$C" | grep -c 'outside-cwd.txt')" "3" "I9: outside-cwd file in both --stat and ## Diff (stat, diff --git a/, diff --git b/)"

# I10: argument and ref validation
(cd "$TMP" && "$SCRIPT" review-package "$SPEC" "$BASE" >/dev/null 2>&1); CODE=$?
assert_eq "$CODE" "2" "usage: wrong arg count exits 2"
(cd "$TMP" && "$SCRIPT" review-package "$SPEC" no-such-base "$HEAD_SHA" >/dev/null 2>&1); CODE=$?
assert_eq "$CODE" "2" "base unresolvable exits 2"
(cd "$TMP" && "$SCRIPT" review-package "$SPEC" "$BASE" no-such-head >/dev/null 2>&1); CODE=$?
assert_eq "$CODE" "2" "head unresolvable exits 2"

# I10: missing spec.md / progress.md / Ruling lines
SPEC_B="$TMP/docs/specs/031-bare"; mkdir -p "$SPEC_B"
C=$(cd "$TMP" && cat "$("$SCRIPT" review-package "$SPEC_B" "$BASE" "$HEAD_SHA" 2>/dev/null)" 2>/dev/null)
assert_contains "$C" "not provided" "spec.md absent: package says not provided"
assert_empty "$(echo "$C" | sed -n '/^## Rulings/,/^## Coverage/p' | grep 'Ruling:')" "progress absent: no rulings emitted"
SPEC_N="$TMP/docs/specs/032-noruling"; mkdir -p "$SPEC_N"
printf '# SDD progress — spec: docs/specs/032-noruling/\nTask T1: complete — commits abc1234..def5678 — tests: ok\n' > "$SPEC_N/progress.md"
C=$(cd "$TMP" && cat "$("$SCRIPT" review-package "$SPEC_N" "$BASE" "$HEAD_SHA" 2>/dev/null)" 2>/dev/null)
assert_empty "$(echo "$C" | sed -n '/^## Rulings/,/^## Coverage/p' | grep 'Ruling:')" "progress without Ruling lines: rulings section empty"

# I10: progress exclusion removes the progress hunk from ## Diff but keeps Rulings
C=$(cd "$TMP" && cat "$("$SCRIPT" review-package "$SPEC" "$BASE" "$HEAD_SHA" 2>/dev/null)" 2>/dev/null)
assert_empty "$(echo "$C" | sed -n '/^## Diff/,$p' | grep 'progress.md')" "AC-2.4: progress.md excluded from ## Diff"
assert_empty "$(echo "$C" | sed -n '/^## Range/,/^## Spec/p' | grep 'progress.md')" "AC-2.4: progress.md excluded from --stat"
assert_contains "$(echo "$C" | sed -n '/^## Rulings/,/^## Coverage/p')" "Ruling: chose A" "AC-2.4: progress exclusion keeps ruling in ## Rulings"

# I10: spec dir outside the repo -> no exclusion pathspec, still succeeds
mkdir -p "$TMP_OUT/spec"; echo "# Outside Spec" > "$TMP_OUT/spec/spec.md"
C=$(cd "$TMP" && cat "$("$SCRIPT" review-package "$TMP_OUT/spec" "$BASE" "$HEAD_SHA" 2>/dev/null)" 2>/dev/null)
assert_contains "$C" "Outside Spec" "spec dir outside repo: package still built"

# Branch #73: Review Focus extraction stops at the next "## " heading of plan.md
SPEC_RF="$TMP/docs/specs/033-rf-stop"; mkdir -p "$SPEC_RF"
printf '# Plan\n\n## Review Focus\n\n1. RF-MARKER-IN\n\n## Wave 0\n\n- WAVE-MARKER-OUT\n' > "$SPEC_RF/plan.md"
C=$(cd "$TMP" && cat "$("$SCRIPT" review-package "$SPEC_RF" "$BASE" "$HEAD_SHA" 2>/dev/null)" 2>/dev/null)
# the embedded ## Plan also contains a Review Focus heading, so keep only the last one (the package's own)
RF_SECTION=$(echo "$C" | awk '/^## Review Focus/ {buf=""} /^## Rulings/ {exit} {buf=buf $0 "\n"} END {printf "%s", buf}')
assert_contains "$RF_SECTION" "RF-MARKER-IN" "review focus: section includes plan's Review Focus content"
assert_empty "$(echo "$RF_SECTION" | grep 'WAVE-MARKER-OUT')" "review focus: extraction stops at next ## heading"

# AC-6.3: non-descendant head
g checkout -q -b side "$BASE"; g commit -q --allow-empty -m side
SIDE=$(g rev-parse HEAD)
(cd "$TMP" && "$SCRIPT" review-package "$SPEC" "$HEAD_SHA" "$SIDE" >/dev/null 2>&1); CODE=$?
assert_exit_nonzero "$CODE" "AC-6.3: non-descendant range rejected"

# 034 AC-1.2: too few arguments names the dash form
USAGE_OUT=$("$(cd "$(dirname "$0")/../.." && pwd)/bin/sdd" review-package 2>&1)
assert_eq "$?" "2" "034 AC-1.2: too few arguments: exit 2"
assert_contains "$USAGE_OUT" "review-package <spec-dir|->" "034 AC-1.2: usage names the dash form"

for args in "a" "a b" "a b c d e"; do
  # shellcheck disable=SC2086 -- word splitting intended
  OUT=$("$SCRIPT" review-package $args 2>&1); CODE=$?
  assert_eq "$CODE" "2" "034 AC-1.2: '$args': exit 2"
  assert_contains "$OUT" "review-package <spec-dir|->" "034 AC-1.2: '$args': names the dash form"
done

summarize
