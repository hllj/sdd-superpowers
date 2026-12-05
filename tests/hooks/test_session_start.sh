#!/usr/bin/env bash
set -uo pipefail  # intentionally omits -e: tests call commands that return non-zero
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/scripts/hooks/session-start.sh"

echo "--- test_session_start.sh ---"

TMP=$(mktemp -d)
mkdir -p "$TMP/docs/specs/011-plugin-hooks"
mkdir -p "$TMP/.claude/memory"
echo "# Foundation content" > "$TMP/.claude/memory/foundation.md"
echo "- [Memory](test.md)" > "$TMP/.claude/memory/MEMORY.md"
cat > "$TMP/docs/specs/011-plugin-hooks/spec.md" <<'SPEC'
# Feature 011: Plugin Hooks
**Status:** Approved
## Problem Statement
Test spec content line 3
SPEC
INPUT=$(jq -n --arg cwd "$TMP" \
  '{"hook_event_name":"SessionStart","session_id":"t1","cwd":$cwd}')

# AC-2.1: foundation.md and MEMORY.md injected from .claude/memory/
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" CWD="$TMP" bash "$SCRIPT" <<< "$INPUT")
assert_contains "$OUTPUT" "Foundation content" "AC-2.1: foundation.md injected from .claude/memory/"
assert_contains "$OUTPUT" "Memory" "AC-2.1: MEMORY.md injected from .claude/memory/"

# active spec summary injected
OUTPUT=$(cd "$TMP" && git() { echo "011-plugin-hooks"; }; export -f git; \
         CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" CWD="$TMP" bash "$SCRIPT" <<< "$INPUT")
assert_contains "$OUTPUT" "Feature 011" "spec.md first 50 lines injected"

# AC-2.2: silent outside SDD project
TMP_NOSDD=$(mktemp -d)
INPUT_NOSDD=$(jq -n --arg cwd "$TMP_NOSDD" \
  '{"hook_event_name":"SessionStart","session_id":"t1","cwd":$cwd}')
OUTPUT_NOSDD=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT_NOSDD")
assert_empty "$OUTPUT_NOSDD" "AC-2.2: no output outside SDD project"

# --- spec 031: progress section ---
FIX="$SCRIPT_DIR/fixtures"
SPEC_DIR="$TMP/docs/specs/011-plugin-hooks"
run_session_start() {
  (cd "$TMP" && git() { echo "011-plugin-hooks"; }; export -f git; \
   CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" CWD="$TMP" bash "$SCRIPT" <<< "$INPUT")
}
ctx_of() { echo "$1" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null; }
# first line number of a pattern in a context string, 0 when absent
line_of() { echo "$1" | grep -n -m1 -- "$2" | cut -d: -f1 | grep . || echo 0; }

# No progress.md yet: the other sections must be unchanged and no progress section appears.
CTX_NONE=$(ctx_of "$(run_session_start)")
assert_eq "$(echo "$CTX_NONE" | grep -c 'Active spec progress')" "0" \
  "AC-4.4: no progress.md -> no progress section"
assert_contains "$CTX_NONE" "Foundation content" "AC-4.4: no progress.md -> foundation still injected"
assert_contains "$CTX_NONE" "Feature 011" "AC-4.4: no progress.md -> spec head still injected"
assert_contains "$CTX_NONE" "test.md" "AC-4.4: no progress.md -> MEMORY.md still injected"

# AC-4.1: section with phase, handoff and tail
cp "$FIX/progress_normal.md" "$SPEC_DIR/progress.md"
OUT_P=$(run_session_start)
CTX_P=$(ctx_of "$OUT_P")
assert_contains "$CTX_P" "=== Active spec progress: ${SPEC_DIR}/progress.md ===" \
  "AC-4.1: progress section header names the spec progress.md"
assert_contains "$CTX_P" "^Phase: plan — started — 2026-12-03$" \
  "AC-4.1: progress section has the last Phase line"
assert_contains "$CTX_P" "^Handoff: plan — done: spec approved; plan outline drafted" \
  "AC-4.1: progress section has the last Handoff line"
assert_contains "$CTX_P" "Ruling: keep scope to the hook library" \
  "AC-4.1: progress section has the tail lines"

# AC-4.3: section order foundation, progress, MEMORY, spec head
L_F=$(line_of "$CTX_P" "=== .claude/memory/foundation.md ===")
L_P=$(line_of "$CTX_P" "=== Active spec progress:")
L_M=$(line_of "$CTX_P" "=== .claude/memory/MEMORY.md ===")
L_S=$(line_of "$CTX_P" "=== Active spec: ")
assert_eq "$([[ "$L_F" -gt 0 && "$L_P" -gt "$L_F" && "$L_M" -gt "$L_P" && "$L_S" -gt "$L_M" ]] && echo ordered || echo "f=$L_F p=$L_P m=$L_M s=$L_S")" \
  "ordered" "AC-4.3: section order foundation, progress, MEMORY, spec"

# AC-4.5: stale handoff is rendered stale
cp "$FIX/progress_stale_handoff.md" "$SPEC_DIR/progress.md"
CTX_S=$(ctx_of "$(run_session_start)")
assert_contains "$CTX_S" "^Handoff: stale — Handoff: specify — done: spec approved" \
  "AC-4.5: stale handoff rendered stale"

# Degenerate: identity-only progress yields none lines and valid JSON
cp "$FIX/progress_identity_only.md" "$SPEC_DIR/progress.md"
OUT_I=$(run_session_start)
echo "$OUT_I" | jq -e . >/dev/null 2>&1
assert_eq "$?" "0" "identity-only progress yields valid JSON"
CTX_I=$(ctx_of "$OUT_I")
assert_contains "$CTX_I" "^Phase: none$" "identity-only progress yields Phase: none"
assert_contains "$CTX_I" "^Handoff: none$" "identity-only progress yields Handoff: none"

# Degenerate: CRLF progress yields valid JSON with no carriage return in the phase line
cp "$FIX/progress_crlf.md" "$SPEC_DIR/progress.md"
OUT_C=$(run_session_start)
echo "$OUT_C" | jq -e . >/dev/null 2>&1
assert_eq "$?" "0" "CRLF progress yields valid JSON"
CTX_C=$(ctx_of "$OUT_C")
assert_contains "$CTX_C" "^Phase: execute — started — 2026-12-03$" \
  "CRLF progress: phase line parsed without carriage return"

# NFR: a 2000-line progress.md stays under 5s and still yields the right phase
{
  echo "# SDD progress — spec: docs/specs/011-plugin-hooks/"
  for i in $(seq 1 1997); do echo "Ruling: filler-$i — why — cost if wrong: none"; done
  echo "Phase: execute — started — 2026-12-03"
  echo "Handoff: execute — done: filler — next: finish — open: none"
} > "$SPEC_DIR/progress.md"
T_START=$(date +%s)
OUT_B=$(run_session_start)
T_END=$(date +%s)
echo "$OUT_B" | jq -e . >/dev/null 2>&1
assert_eq "$?" "0" "2000-line progress yields valid JSON"
assert_contains "$(ctx_of "$OUT_B")" "^Phase: execute — started — 2026-12-03$" \
  "2000-line progress: phase line present"
assert_eq "$([[ $((T_END - T_START)) -lt 5 ]] && echo fast || echo "slow: $((T_END - T_START))s")" "fast" \
  "2000-line progress under 5s"

# On a branch with no spec number, no spec is injected as active
CTX_M=$(ctx_of "$(cd "$TMP" && git() { echo "master"; }; export -f git; \
  CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" CWD="$TMP" bash "$SCRIPT" <<< "$INPUT")")
assert_eq "$(echo "$CTX_M" | grep -c 'Active spec')" "0" "master: no spec injected as active"
assert_contains "$CTX_M" "Foundation content" "master: foundation still injected"

rm -rf "$TMP" "$TMP_NOSDD"
summarize
