#!/usr/bin/env bash
set -uo pipefail  # intentionally omits -e: tests call commands that return non-zero
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
STATE_SETTER="$PLUGIN_ROOT/scripts/hooks/pre-write-edit-state.sh"
STOP_SCRIPT="$PLUGIN_ROOT/scripts/hooks/stop.sh"

echo "--- test_stop.sh ---"

TMP=$(mktemp -d)
mkdir -p "$TMP/docs/specs"
SESSION_ID="test-stop-session-$$"
trap 'rm -f "${TMPDIR:-/tmp}"/sdd-st*"${SESSION_ID}"*' EXIT
STATE_FILE="${TMPDIR:-/tmp}/sdd-state-${SESSION_ID}.json"

make_state_input() {
  jq -n --arg cwd "$1" --arg sid "$2" --arg tool "$3" \
    '{"hook_event_name":"PreToolUse","session_id":$sid,"cwd":$cwd,
      "tool_name":$tool,"tool_input":{"file_path":"/tmp/x.sh"}}'
}

make_stop_input() {
  jq -n --arg cwd "$1" --arg sid "$2" \
    '{"hook_event_name":"Stop","session_id":$sid,"cwd":$cwd}'
}

# AC-6.1: Stop silent when no writes
rm -f "$STATE_FILE"
INPUT=$(make_stop_input "$TMP" "$SESSION_ID")
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STOP_SCRIPT" <<< "$INPUT")
assert_empty "$OUTPUT" "AC-6.1: silent Stop when no writes occurred"

# FR-8: State setter creates flag on Write
INPUT_W=$(make_state_input "$TMP" "$SESSION_ID" "Write")
CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STATE_SETTER" <<< "$INPUT_W" > /dev/null
HAD=$(jq -r '.had_writes' "$STATE_FILE" 2>/dev/null || echo "false")
assert_json_field "{\"had_writes\":$HAD}" '.had_writes' "true" \
  "FR-8: had_writes true after Write"

# AC-6.2: Stop injects reminders when had_writes true
INPUT=$(make_stop_input "$TMP" "$SESSION_ID")
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STOP_SCRIPT" <<< "$INPUT")
assert_contains "$OUTPUT" "memory" "AC-6.2: memory save reminder injected"
assert_contains "$OUTPUT" "verification-before-completion" \
  "AC-6.2: verification reminder injected"

# AC-6.3: State file removed after Stop reads it
if [ -f "$STATE_FILE" ]; then
  FAIL=$((FAIL + 1)); echo "  FAIL: AC-6.3: state file not removed after Stop"
else
  PASS=$((PASS + 1)); echo "  PASS: AC-6.3: state file removed after Stop"
fi

# 033 AC-1.1: the reminder reaches the agent through additionalContext
arm() { CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STATE_SETTER" <<< "$(make_state_input "$TMP" "$1" "Write")" > /dev/null; }
stop_run() { CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STOP_SCRIPT" <<< "$(make_stop_input "$TMP" "$1")"; }
SID="${SESSION_ID}-ac11"; arm "$SID"; OUT=$(stop_run "$SID")
assert_json_field "$OUT" '.hookSpecificOutput.hookEventName' "Stop" "033 AC-1.1: hookEventName is Stop"
assert_contains "$(jq -r '.hookSpecificOutput.additionalContext // empty' <<< "$OUT")" "session-wrap" "033 AC-1.1: additionalContext carries the reminder"
assert_eq "$(jq 'has("systemMessage")' <<< "$OUT")" "false" "033 AC-1.1: no systemMessage"
# AC-1.4
assert_contains "$OUT" "If the work is finished" "033 AC-1.4: wrap is conditional"
assert_eq "$(grep -c 'Session end' <<< "$OUT")" "0" "033 AC-1.4: does not claim the session ended"
# AC-1.2: once per session
arm "$SID"
assert_empty "$(stop_run "$SID")" "033 AC-1.2: second write in a reminded session is silent"
# AC-1.3: stop_hook_active is silent and does not consume the reminder
SID="${SESSION_ID}-ac13"; arm "$SID"
OUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STOP_SCRIPT" <<< "$(make_stop_input "$TMP" "$SID" | jq '.stop_hook_active=true')")
assert_empty "$OUT" "033 AC-1.3: silent while stop_hook_active"
assert_contains "$(stop_run "$SID")" "session-wrap" "033 AC-1.3: the session still gets its reminder"

# FR-8: State setter fires on Edit too
SESSION_ID2="${SESSION_ID}-edit"
STATE_FILE2="${TMPDIR:-/tmp}/sdd-state-${SESSION_ID2}.json"
INPUT_E=$(make_state_input "$TMP" "$SESSION_ID2" "Edit")
CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STATE_SETTER" <<< "$INPUT_E" > /dev/null
HAD2=$(jq -r '.had_writes' "$STATE_FILE2" 2>/dev/null || echo "false")
assert_json_field "{\"had_writes\":$HAD2}" '.had_writes' "true" \
  "FR-8: had_writes true after Edit"
rm -f "$STATE_FILE2"

# AC-4.1: stop message lists all four memory types
SESSION_ID_41="${SESSION_ID}-ac41"
STATE_FILE_41="${TMPDIR:-/tmp}/sdd-state-${SESSION_ID_41}.json"
INPUT_W41=$(make_state_input "$TMP" "$SESSION_ID_41" "Write")
CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STATE_SETTER" <<< "$INPUT_W41" > /dev/null
INPUT41=$(make_stop_input "$TMP" "$SESSION_ID_41")
OUTPUT41=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STOP_SCRIPT" <<< "$INPUT41")
MSG41=$(echo "$OUTPUT41" | jq -r '.hookSpecificOutput.additionalContext // empty')
assert_contains "$MSG41" "feedback" \
  "AC-4.1: stop message mentions feedback type"
assert_contains "$MSG41" "project" \
  "AC-4.1: stop message mentions project type"
assert_contains "$MSG41" "user" \
  "AC-4.1: stop message mentions user type"
assert_contains "$MSG41" "reference" \
  "AC-4.1: stop message mentions reference type"

# AC-4.2: stop message names session-wrap skill
assert_contains "$MSG41" "session-wrap" \
  "AC-4.2: stop message names session-wrap skill"

# --- spec 031: handoff reminder ---
FIX="$SCRIPT_DIR/fixtures"
HANDOFF_SENTENCE="append a Handoff via session-wrap"
# The Stop message exactly as it is today, when no handoff reminder applies.
BASE_MSG=$'SDD reminder. If the work is finished, invoke session-wrap to capture memory and lessons:\n  - feedback: approach corrections or validations received this session?\n  - project: status, goal, or deadline changes?\n  - user: new preferences or expertise observed?\n  - reference: external resources encountered?\n\nVerification: run verification-before-completion before claiming any work is done. If the work is not finished, carry on and ignore this.'

# stop_message <project-root> <branch> <suffix>: arm had_writes, run Stop, print additionalContext
stop_message() {
  local root="$1" branch="$2" sid="${SESSION_ID}-$3" inp state
  state="${TMPDIR:-/tmp}/sdd-state-${sid}.json"
  CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STATE_SETTER" <<< "$(make_state_input "$root" "$sid" "Write")" > /dev/null
  inp=$(make_stop_input "$root" "$sid")
  (cd "$root" && export FAKE_BRANCH="$branch"; git() { echo "$FAKE_BRANCH"; }; export -f git; \
   CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$STOP_SCRIPT" <<< "$inp") | jq -r '.hookSpecificOutput.additionalContext // empty'
  rm -f "$state"
}

TMP_P=$(mktemp -d)
SPEC_P="$TMP_P/docs/specs/011-plugin-hooks"
mkdir -p "$SPEC_P"
echo "# Feature 011" > "$SPEC_P/spec.md"

# AC-7.1: writes + unfinished progress -> handoff sentence
cp "$FIX/progress_normal.md" "$SPEC_P/progress.md"
MSG_UNF=$(stop_message "$TMP_P" "011-plugin-hooks" "ac71")
assert_contains "$MSG_UNF" "$HANDOFF_SENTENCE" \
  "AC-7.1: writes + unfinished progress -> message contains '$HANDOFF_SENTENCE'"
assert_contains "$MSG_UNF" "session-wrap" \
  "AC-7.1: reminder message still names session-wrap"

# AC-7.2: writes + no progress.md -> message unchanged
rm -f "$SPEC_P/progress.md"
MSG_NOP=$(stop_message "$TMP_P" "011-plugin-hooks" "ac72a")
assert_eq "$MSG_NOP" "$BASE_MSG" "AC-7.2: writes + no progress -> message unchanged"

# AC-7.2: writes + finished progress -> message unchanged
cp "$FIX/progress_finished.md" "$SPEC_P/progress.md"
MSG_FIN=$(stop_message "$TMP_P" "011-plugin-hooks" "ac72b")
assert_eq "$MSG_FIN" "$BASE_MSG" "AC-7.2: writes + finished progress -> message unchanged"

# AC-7.2: reopened after finish counts as unfinished -> handoff sentence
cp "$FIX/progress_reopened.md" "$SPEC_P/progress.md"
MSG_REO=$(stop_message "$TMP_P" "011-plugin-hooks" "ac72c")
assert_contains "$MSG_REO" "$HANDOFF_SENTENCE" \
  "AC-7.2: reopened after finish -> message contains '$HANDOFF_SENTENCE'"

# AC-7.3: the Stop hook modifies nothing under docs/specs
cp "$FIX/progress_normal.md" "$SPEC_P/progress.md"
find "$TMP_P/docs/specs" -exec touch -t 202001010000 {} +
MARKER="$TMP_P/marker"; touch "$MARKER"
stop_message "$TMP_P" "011-plugin-hooks" "ac73" > /dev/null
CHANGED=$(find "$TMP_P/docs/specs" -newer "$MARKER")
assert_empty "$CHANGED" "AC-7.3: stop hook modifies nothing under docs/specs"

rm -rf "$TMP" "$TMP_P"

# 034 AC-2.1: no session id means no reminder and no marker
NOID_TMP=$(mktemp -d)
mkdir -p "$NOID_TMP/p/docs/specs"
CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" TMPDIR="$NOID_TMP" bash "$STATE_SETTER" <<< "$(make_state_input "$NOID_TMP/p" "" "Write")" > /dev/null
OUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" TMPDIR="$NOID_TMP" bash "$STOP_SCRIPT" <<< "$(make_stop_input "$NOID_TMP/p" "")")
assert_empty "$OUT" "034 AC-2.1: no session_id: Stop prints nothing"
assert_eq "$(find "$NOID_TMP" -name 'sdd-stop-reminded-*' | wc -l | tr -d ' ')" "0" "034 AC-2.1: no session_id: no reminder marker"
rm -rf "$NOID_TMP"

summarize
