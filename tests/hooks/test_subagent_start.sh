#!/usr/bin/env bash
set -uo pipefail  # intentionally omits -e: tests call commands that return non-zero
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/scripts/hooks/subagent-start.sh"

echo "--- test_subagent_start.sh ---"

TMP=$(mktemp -d)
mkdir -p "$TMP/docs/specs/011-plugin-hooks"
cat > "$TMP/docs/specs/011-plugin-hooks/spec.md" <<'EOF'
# Feature 011: Plugin Hooks
**Status:** Approved
## Problem Statement
Hooks provide automatic SDD enforcement.
This is the objective content.
EOF

INPUT=$(jq -n --arg cwd "$TMP" \
  '{"hook_event_name":"SubagentStart","session_id":"t1","cwd":$cwd}')

# AC-5.1: spec title, path, and objective injected
OUTPUT=$(cd "$TMP" && git() { echo "011-plugin-hooks"; }; export -f git; \
         CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" CWD="$TMP" bash "$SCRIPT" <<< "$INPUT")
assert_contains "$OUTPUT" "Feature 011" "AC-5.1: spec title injected"
assert_contains "$OUTPUT" "011-plugin-hooks/spec.md" "AC-5.1: spec path injected"
assert_contains "$OUTPUT" "Hooks provide automatic" "AC-5.1: objective content injected"

# AC-5.2: silent when no active spec
TMP_EMPTY=$(mktemp -d)
mkdir -p "$TMP_EMPTY/docs/specs"
INPUT_EMPTY=$(jq -n --arg cwd "$TMP_EMPTY" \
  '{"hook_event_name":"SubagentStart","session_id":"t1","cwd":$cwd}')
OUTPUT_EMPTY=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" CWD="$TMP_EMPTY" \
  bash "$SCRIPT" <<< "$INPUT_EMPTY")
assert_empty "$OUTPUT_EMPTY" "AC-5.2: silent when no active spec"

# Must-not: no full memory context
if echo "$OUTPUT" | grep -qi "foundation\|constitution"; then
  FAIL=$((FAIL + 1)); echo "  FAIL: FR-7 must-not: memory context injected in subagent"
else
  PASS=$((PASS + 1)); echo "  PASS: FR-7 must-not: no memory context in subagent"
fi

# --- spec 031: progress lines ---
FIX="$SCRIPT_DIR/fixtures"
SPEC_DIR="$TMP/docs/specs/011-plugin-hooks"
ctx_of() { echo "$1" | jq -r '.hookSpecificOutput.additionalContext // empty' 2>/dev/null; }
line_of() { echo "$1" | grep -n -m1 -- "$2" | cut -d: -f1 | grep . || echo 0; }
# run the hook against $1 (project root) with the fake branch name $2
run_subagent_start() {
  local root="$1" branch="$2" inp
  inp=$(jq -n --arg cwd "$root" '{"hook_event_name":"SubagentStart","session_id":"t1","cwd":$cwd}')
  (cd "$root" && export FAKE_BRANCH="$branch"; git() { echo "$FAKE_BRANCH"; }; export -f git; \
   CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" CWD="$root" bash "$SCRIPT" <<< "$inp")
}

# AC-5.1: spec and progress -> title, objective, then phase and handoff
cp "$FIX/progress_normal.md" "$SPEC_DIR/progress.md"
CTX_SP=$(ctx_of "$(run_subagent_start "$TMP" "011-plugin-hooks")")
L_T=$(line_of "$CTX_SP" "^Title: Feature 011")
L_O=$(line_of "$CTX_SP" "This is the objective content")
L_PH=$(line_of "$CTX_SP" "^Phase: plan — started — 2026-12-03$")
L_HO=$(line_of "$CTX_SP" "^Handoff: plan — done: spec approved")
assert_eq "$([[ "$L_T" -gt 0 && "$L_O" -gt "$L_T" && "$L_PH" -gt "$L_O" && "$L_HO" -gt "$L_PH" ]] && echo ordered || echo "t=$L_T o=$L_O p=$L_PH h=$L_HO")" \
  "ordered" "AC-5.1: spec and progress -> title, objective, then phase and handoff"

# AC-5.1: absent handoff rendered none (phase only in the log)
printf '# SDD progress — spec: docs/specs/011-plugin-hooks/\nPhase: specify — started — 2026-12-02\n' > "$SPEC_DIR/progress.md"
CTX_NH=$(ctx_of "$(run_subagent_start "$TMP" "011-plugin-hooks")")
assert_contains "$CTX_NH" "^Phase: specify — started — 2026-12-02$" \
  "AC-5.1: phase-only progress -> phase emitted"
assert_contains "$CTX_NH" "^Handoff: none$" \
  "AC-5.1: absent handoff rendered none"

# AC-5.2: progress without spec.md -> phase and handoff emitted
TMP_NOSPEC=$(mktemp -d)
mkdir -p "$TMP_NOSPEC/docs/specs/012-no-spec-md"
cp "$FIX/progress_normal.md" "$TMP_NOSPEC/docs/specs/012-no-spec-md/progress.md"
OUT_NS=$(run_subagent_start "$TMP_NOSPEC" "012-no-spec-md")
CTX_NS=$(ctx_of "$OUT_NS")
assert_contains "$CTX_NS" "^Phase: plan — started — 2026-12-03$" \
  "AC-5.2: progress without spec.md -> phase emitted"
assert_contains "$CTX_NS" "^Handoff: plan — done: spec approved" \
  "AC-5.2: progress without spec.md -> handoff emitted"
echo "$OUT_NS" | jq -e . >/dev/null 2>&1
assert_eq "$?" "0" "AC-5.2: progress without spec.md -> valid JSON"

# AC-5.3: no spec.md and identity-only progress -> no output
TMP_NOSPEC_ID=$(mktemp -d)
mkdir -p "$TMP_NOSPEC_ID/docs/specs/013-identity-only"
cp "$FIX/progress_identity_only.md" "$TMP_NOSPEC_ID/docs/specs/013-identity-only/progress.md"
assert_empty "$(run_subagent_start "$TMP_NOSPEC_ID" "013-identity-only")" \
  "AC-5.3: no spec, identity-only progress -> no output"

# AC-5.3: no spec.md and no progress.md -> no output
TMP_NOSPEC_NONE=$(mktemp -d)
mkdir -p "$TMP_NOSPEC_NONE/docs/specs/014-nothing"
assert_empty "$(run_subagent_start "$TMP_NOSPEC_NONE" "014-nothing")" \
  "AC-5.3: no spec, no progress -> no output"

# --- spec 032: agent_type filter (owned by T7). The hook emits only for implementer, spec-challenger, code-reviewer.
cp "$FIX/progress_normal.md" "$SPEC_DIR/progress.md"
# run_with_fixture <fixture-name>: runs the hook on tests/hooks/fixtures/subagent_start_<name>_input.json against $TMP.
run_with_fixture() {
  local inp
  inp=$(sed "s#__CWD_PLACEHOLDER__#${TMP}#" "$FIX/subagent_start_$1_input.json")
  (cd "$TMP" && git() { echo "011-plugin-hooks"; }; export -f git; \
   CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" CWD="$TMP" bash "$SCRIPT" <<< "$inp")
}
BASELINE=$(run_subagent_start "$TMP" "011-plugin-hooks")
assert_empty "$(run_with_fixture explore)" "agent_type Explore → no output"
assert_empty "$(run_with_fixture my_code_reviewer)" "agent_type my-code-reviewer → no output"
assert_eq "$(ctx_of "$(run_with_fixture implementer)")" "$(ctx_of "$BASELINE")" "agent_type implementer → same context as today"
assert_eq "$(ctx_of "$(run_with_fixture plugin_implementer)")" "$(ctx_of "$BASELINE")" "agent_type sdd-superpowers:implementer → same context as today"
assert_contains "$(ctx_of "$(run_with_fixture plugin_implementer)")" "Feature 011" "agent_type sdd-superpowers:implementer → context"
assert_contains "$(ctx_of "$BASELINE")" "Feature 011" "no agent_type → unchanged (context emitted)"

rm -rf "$TMP" "$TMP_EMPTY" "$TMP_NOSPEC" "$TMP_NOSPEC_ID" "$TMP_NOSPEC_NONE"
summarize
