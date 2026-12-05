#!/usr/bin/env bash
# tests/hooks/test_progress_lib.sh — unit tests for scripts/lib/progress.sh (spec 031)
set -uo pipefail  # intentionally omits -e: tests call functions that return non-zero
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
FIX="$SCRIPT_DIR/fixtures"
LIB="$PLUGIN_ROOT/scripts/lib/progress.sh"

echo "--- test_progress_lib.sh ---"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# shellcheck source=/dev/null
source "$LIB"

# Local helper: assert a value is non-empty (guards negative cases against vacuous passes).
assert_nonempty() {
  local val="$1" label="$2"
  assert_eq "$([[ -n "$val" ]] && echo yes || echo no)" "yes" "$label"
}

# Local helper: run a function and report only its exit code.
code_of() { "$@" >/dev/null 2>&1; echo $?; }

# --- progress_file ---
SPEC_DIR="$TMP/spec-present"; mkdir -p "$SPEC_DIR"
cp "$FIX/progress_normal.md" "$SPEC_DIR/progress.md"
EMPTY_DIR="$TMP/spec-absent"; mkdir -p "$EMPTY_DIR"
assert_eq "$(progress_file "$SPEC_DIR")" "$SPEC_DIR/progress.md" \
  "progress_file: prints path when progress.md present"
assert_empty "$(progress_file "$EMPTY_DIR")" \
  "progress_file: empty when progress.md absent"

# --- progress_last_phase ---
assert_eq "$(progress_last_phase "$FIX/progress_normal.md")" \
  "Phase: plan — started — 2026-12-03" \
  "progress_last_phase: last Phase: line wins"
assert_empty "$(progress_last_phase "$FIX/progress_identity_only.md")" \
  "progress_last_phase: no Phase line yields empty"
assert_nonempty "$(progress_last_phase "$FIX/progress_normal.md")" \
  "progress_last_phase: control, a file with Phase lines yields output"

# --- progress_last_handoff ---
assert_eq "$(progress_last_handoff "$FIX/progress_normal.md")" \
  "Handoff: plan — done: spec approved; plan outline drafted — next: write Wave 0 contract tasks — open: none" \
  "progress_last_handoff: fresh handoff printed verbatim"
STALE=$(progress_last_handoff "$FIX/progress_stale_handoff.md")
# Prefix match, not ${STALE:0:17}: substring offsets count bytes in the C locale.
assert_eq "$([[ "${STALE}" == "Handoff: stale — "* ]] && echo stale || echo "${STALE}")" "stale" \
  "progress_last_handoff: handoff before last phase is stale"
assert_contains "$STALE" "Handoff: specify — done: spec approved" \
  "progress_last_handoff: stale output keeps the original line"
assert_empty "$(progress_last_handoff "$FIX/progress_identity_only.md")" \
  "progress_last_handoff: no handoff yields empty"
assert_nonempty "$(progress_last_handoff "$FIX/progress_normal.md")" \
  "progress_last_handoff: control, a file with a Handoff line yields output"

# --- progress_is_finished ---
assert_eq "$(code_of progress_is_finished "$FIX/progress_finished.md")" "0" \
  "progress_is_finished: finished when last phase is finish complete (exit 0)"
assert_eq "$(code_of progress_is_finished "$FIX/progress_reopened.md")" "1" \
  "progress_is_finished: reopened after finish is not finished (exit 1)"
assert_eq "$(code_of progress_is_finished "$FIX/progress_identity_only.md")" "1" \
  "progress_is_finished: identity-only is not finished (exit 1)"
assert_eq "$(code_of progress_is_finished "$FIX/progress_normal.md")" "1" \
  "progress_is_finished: mid-pipeline log is not finished (exit 1)"

# --- progress_tail ---
TAIL3=$(progress_tail "$FIX/progress_normal.md" 3)
assert_eq "$(printf '%s\n' "$TAIL3" | wc -l | tr -d ' ')" "3" \
  "progress_tail: returns exactly the last n lines"
assert_contains "$(printf '%s\n' "$TAIL3" | tail -1)" "^Handoff: plan — done" \
  "progress_tail: last returned line is the newest line"

# --- progress_section ---
SEC_ID=$(progress_section "$FIX/progress_identity_only.md" 2000)
assert_contains "$SEC_ID" "^Phase: none$" \
  "progress_section: Phase: none for identity-only"
assert_contains "$SEC_ID" "^Handoff: none$" \
  "progress_section: Handoff: none for identity-only"

SEC_LONG=$(progress_section "$FIX/progress_long_tail.md" 2000)
LONG_BYTES=$(printf '%s' "$SEC_LONG" | LC_ALL=C wc -c | tr -d ' ')
# Bytes are the strict measure: <=2000 bytes implies <=2000 characters.
assert_eq "$([[ "$LONG_BYTES" -gt 0 && "$LONG_BYTES" -le 2000 ]] && echo ok || echo "bytes=$LONG_BYTES")" "ok" \
  "progress_section: budget keeps output within 2000 (bytes, nonzero)"
assert_contains "$SEC_LONG" "^Phase: execute — started — 2026-12-03$" \
  "progress_section: budget keeps the phase line whole"
assert_contains "$SEC_LONG" "^Handoff: execute — done: wave 1 integrated — next: dispatch wave 2 — open: none$" \
  "progress_section: budget keeps the handoff line whole"
assert_contains "$SEC_LONG" "TAIL-NEWEST" \
  "progress_section: budget drops oldest tail, newest tail line present"
# The tail window is the last 15 lines minus Phase:/Handoff: lines; kept lines must be a
# contiguous newest suffix of that window, so the oldest in-window line (decision-03) goes first.
WINDOW=$(progress_tail "$FIX/progress_long_tail.md" 15 | grep -v -e '^Phase:' -e '^Handoff:')
KEPT=$(printf '%s\n' "$SEC_LONG" | tail -n +3)
KEPT_N=$(printf '%s\n' "$KEPT" | wc -l | tr -d ' ')
assert_eq "$(printf '%s\n' "$WINDOW" | head -1 | cut -d' ' -f2)" "decision-03" \
  "progress_section: oldest line inside the 15-line window is decision-03"
assert_empty "$(printf '%s\n' "$SEC_LONG" | grep -F 'decision-03 ')" \
  "progress_section: budget drops the oldest in-window tail line (decision-03) first"
assert_eq "$KEPT" "$(printf '%s\n' "$WINDOW" | tail -n "$KEPT_N")" \
  "progress_section: kept tail is a contiguous newest suffix of the window"
assert_eq "$([[ "$KEPT_N" -ge 1 && "$KEPT_N" -lt 14 ]] && echo ok || echo "kept=$KEPT_N")" "ok" \
  "progress_section: budget actually dropped some window lines"
# Every surviving tail line is whole: it still ends with its final field.
PARTIAL=$(printf '%s\n' "$SEC_LONG" | grep '^Ruling:' | grep -vc 'cost')
assert_eq "$PARTIAL" "0" \
  "progress_section: tail lines are whole, never cut mid-line"

# Multibyte safety across a sweep of budgets that would land inside an em dash.
BAD_UTF8=0
for budget in 1500 1600 1700 1800 1900 1950 1999 2000; do
  OUT=$(progress_section "$FIX/progress_long_tail.md" "$budget")
  [[ -n "$OUT" ]] || { BAD_UTF8=$((BAD_UTF8 + 1)); continue; }
  printf '%s' "$OUT" | iconv -f UTF-8 -t UTF-8 >/dev/null 2>&1 || BAD_UTF8=$((BAD_UTF8 + 1))
done
assert_eq "$BAD_UTF8" "0" \
  "progress_section: never splits a multibyte char (nonempty and valid UTF-8 at every budget)"

# --- CRLF ---
CR_PHASE=$(progress_last_phase "$FIX/progress_crlf.md")
assert_eq "$CR_PHASE" "Phase: execute — started — 2026-12-03" \
  "progress_last_phase: CRLF lines parsed without carriage return"
assert_eq "$([[ "$CR_PHASE" == *$'\r'* ]] && echo has_cr || echo no_cr)" "no_cr" \
  "progress_last_phase: CRLF output has no \\r"
CR_TAIL=$(progress_tail "$FIX/progress_crlf.md" 4)
assert_eq "$([[ "$CR_TAIL" == *$'\r'* ]] && echo has_cr || echo no_cr)" "no_cr" \
  "progress_tail: CRLF output has no \\r"

# --- missing file (negative path) ---
MISSING="$TMP/does-not-exist/progress.md"
assert_eq "$(code_of progress_last_phase "$MISSING")" "0" \
  "missing file: progress_last_phase exits 0"
assert_empty "$(progress_last_phase "$MISSING")" \
  "missing file: progress_last_phase prints nothing"
assert_eq "$(code_of progress_last_handoff "$MISSING")" "0" \
  "missing file: progress_last_handoff exits 0"
assert_empty "$(progress_last_handoff "$MISSING")" \
  "missing file: progress_last_handoff prints nothing"
assert_eq "$(code_of progress_tail "$MISSING" 15)" "0" \
  "missing file: progress_tail exits 0"
assert_empty "$(progress_tail "$MISSING" 15)" \
  "missing file: progress_tail prints nothing"
assert_eq "$(code_of progress_section "$MISSING" 2000)" "0" \
  "missing file: progress_section exits 0"
assert_empty "$(progress_section "$MISSING" 2000)" \
  "missing file: progress_section prints nothing"
assert_eq "$(code_of progress_is_finished "$MISSING")" "1" \
  "missing file: progress_is_finished exits 1 (not finished)"
assert_nonempty "$(progress_section "$FIX/progress_normal.md" 2000)" \
  "missing file: control, the same functions do produce output for a present file"

# --- performance on a 2000-line file ---
BIG="$TMP/big-progress.md"
{
  echo "# SDD progress — spec: docs/specs/099-sample/"
  for i in $(seq 1 1997); do echo "Ruling: filler-$i — why — cost if wrong: none"; done
  echo "Phase: execute — started — 2026-12-03"
  echo "Handoff: execute — done: filler — next: finish — open: none"
} > "$BIG"
START=$(date +%s)
BIG_PHASE=$(progress_last_phase "$BIG")
BIG_HANDOFF=$(progress_last_handoff "$BIG")
BIG_TAIL=$(progress_tail "$BIG" 15)
BIG_SECTION=$(progress_section "$BIG" 2000)
progress_is_finished "$BIG" >/dev/null 2>&1
END=$(date +%s)
assert_eq "$BIG_PHASE" "Phase: execute — started — 2026-12-03" \
  "2000-line file: last phase correct"
assert_eq "$BIG_HANDOFF" "Handoff: execute — done: filler — next: finish — open: none" \
  "2000-line file: handoff correct and fresh"
assert_eq "$(printf '%s\n' "$BIG_TAIL" | wc -l | tr -d ' ')" "15" \
  "2000-line file: tail has 15 lines"
assert_contains "$BIG_SECTION" "^Phase: execute — started" \
  "2000-line file: section carries the phase"
# Whole-second clock: allow one tick of boundary jitter, so this means "under about 1s".
assert_eq "$([[ $((END - START)) -le 1 ]] && echo fast || echo "slow: $((END - START))s")" "fast" \
  "2000-line file under 1s"

# --- remaining branches ---
NOPHASE="$TMP/nophase.md"
printf '# SDD progress — spec: docs/specs/098-x/\nHandoff: none — done: a — next: b — open: none\n' > "$NOPHASE"
assert_eq "$(progress_last_handoff "$NOPHASE")" "Handoff: none — done: a — next: b — open: none" \
  "progress_last_handoff: handoff with no Phase line is printed fresh, not stale"

assert_eq "$(code_of progress_tail "$FIX/progress_normal.md" abc)" "0" \
  "progress_tail: non-numeric n exits 0"
assert_empty "$(progress_tail "$FIX/progress_normal.md" abc)" \
  "progress_tail: non-numeric n prints nothing"

assert_eq "$(progress_section "$FIX/progress_long_tail.md" abc)" "$(progress_section "$FIX/progress_long_tail.md" 2000)" \
  "progress_section: non-numeric max falls back to 2000"

TIGHT=$(progress_section "$FIX/progress_long_tail.md" 50)
assert_eq "$(code_of progress_section "$FIX/progress_long_tail.md" 50)" "0" \
  "progress_section: phase+handoff over budget exits 0"
assert_eq "$(printf '%s\n' "$TIGHT" | wc -l | tr -d ' ')" "2" \
  "progress_section: phase+handoff over budget prints no tail lines"
assert_contains "$TIGHT" "^Phase: execute — started — 2026-12-03$" \
  "progress_section: phase+handoff over budget keeps the phase line whole"
assert_contains "$TIGHT" "^Handoff: execute — done: wave 1 integrated — next: dispatch wave 2 — open: none$" \
  "progress_section: phase+handoff over budget keeps the handoff line whole"

SEC_NORMAL=$(progress_section "$FIX/progress_normal.md" 2000)
assert_eq "$(printf '%s\n' "$SEC_NORMAL" | grep -c '^Phase:')" "1" \
  "progress_section: Phase: appears exactly once (tail excludes Phase: lines)"
assert_eq "$(printf '%s\n' "$SEC_NORMAL" | grep -c '^Handoff:')" "1" \
  "progress_section: Handoff: appears exactly once (tail excludes Handoff: lines)"

summarize
