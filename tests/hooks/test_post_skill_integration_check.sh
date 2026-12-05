#!/usr/bin/env bash
set -uo pipefail  # intentionally omits -e: tests call commands that return non-zero
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/scripts/hooks/post-skill-integration-check.sh"

echo "--- test_post_skill_integration_check.sh ---"

TMP=$(mktemp -d)
mkdir -p "$TMP/docs/specs" "$TMP/.claude"

make_input() {
  jq -n --arg cwd "$1" --arg skill "$2" \
    '{"hook_event_name":"PostToolUse","session_id":"t1","cwd":$cwd,
      "tool_name":"Skill","tool_input":{"skill":$skill}}'
}

# AC-2.5: silent when no manifest file exists
INPUT=$(make_input "$TMP" "sdd-specify")
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT")
assert_empty "$OUTPUT" "AC-2.5: silent when .claude/integrations.md missing"

# AC-2.5 / AC-5.2: silent when manifest has zero data rows (scaffolded empty manifest)
cat > "$TMP/.claude/integrations.md" <<'EOF'
# Custom Integrations

| Trigger Skill | Custom Skill | Purpose |
|---|---|---|
EOF
INPUT=$(make_input "$TMP" "sdd-specify")
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT")
assert_empty "$OUTPUT" "AC-2.5: silent when manifest has zero data rows"

# AC-2.1: one matching row surfaces the custom skill and purpose
cat > "$TMP/.claude/integrations.md" <<'EOF'
# Custom Integrations

| Trigger Skill | Custom Skill | Purpose |
|---|---|---|
| sdd-specify | jira-ticket | Create a Jira ticket for the new feature spec |
EOF
INPUT=$(make_input "$TMP" "sdd-specify")
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT")
assert_contains "$OUTPUT" "jira-ticket" "AC-2.1: matched custom skill name in context"
assert_contains "$OUTPUT" "Create a Jira ticket for the new feature spec" "AC-2.1: matched purpose in context"
assert_json_field "$OUTPUT" ".hookSpecificOutput.hookEventName" "PostToolUse" "AC-2.1: correct hookEventName"

# AC-2.5: silent when Trigger Skill doesn't match the completed skill
INPUT=$(make_input "$TMP" "sdd-plan")
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT")
assert_empty "$OUTPUT" "AC-2.5: silent when no Trigger Skill row matches"

# AC-3.1: multiple rows sharing the same Trigger Skill are all surfaced
cat > "$TMP/.claude/integrations.md" <<'EOF'
# Custom Integrations

| Trigger Skill | Custom Skill | Purpose |
|---|---|---|
| sdd-review | confluence-update | Update the Confluence page with review outcomes |
| sdd-review | notify-team | Post a summary to the team channel |
EOF
INPUT=$(make_input "$TMP" "sdd-review")
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT")
assert_contains "$OUTPUT" "confluence-update" "AC-3.1: first matching skill surfaced"
assert_contains "$OUTPUT" "notify-team" "AC-3.1: second matching skill surfaced"

# Reliability: malformed row (missing a column) is skipped without crashing; well-formed row still matches
cat > "$TMP/.claude/integrations.md" <<'EOF'
# Custom Integrations

| Trigger Skill | Custom Skill | Purpose |
|---|---|---|
| sdd-execute | broken-row |
| sdd-execute | deploy-notify | Notify ops channel after implementation |
EOF
INPUT=$(make_input "$TMP" "sdd-execute")
EXIT_CODE=0
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT") || EXIT_CODE=$?
assert_exit_zero "$EXIT_CODE" "Reliability: malformed row does not crash the hook"
assert_contains "$OUTPUT" "deploy-notify" "Reliability: well-formed row still matches despite malformed sibling"

# Documented limitation: a literal "|" in Purpose (unescaped GFM pipe) truncates
# the value at that pipe instead of crashing — this is a known, documented boundary
# (see sdd-integrations/SKILL.md Constraints), not a regression risk to silently worsen.
cat > "$TMP/.claude/integrations.md" <<'EOF'
# Custom Integrations

| Trigger Skill | Custom Skill | Purpose |
|---|---|---|
| sdd-review | pipe-purpose | Notify #eng | urgent flag set |
EOF
INPUT=$(make_input "$TMP" "sdd-review")
EXIT_CODE=0
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT") || EXIT_CODE=$?
assert_exit_zero "$EXIT_CODE" "Documented limitation: literal pipe in Purpose does not crash the hook"
assert_contains "$OUTPUT" "pipe-purpose" "Documented limitation: custom skill name still matched despite pipe in Purpose"

# The Skill tool sends the name as `skill`, usually namespaced with the plugin
cat > "$TMP/.claude/integrations.md" <<'EOF2'
| Trigger Skill | Custom Skill | Purpose |
|---|---|---|
| sdd-plan | real-payload | p |
EOF2
for name in sdd-plan sdd-superpowers:sdd-plan; do
  INPUT=$(jq -n --arg cwd "$TMP" --arg s "$name" '{cwd:$cwd,tool_name:"Skill",tool_input:{skill:$s}}')
  OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT")
  assert_contains "$OUTPUT" "real-payload" "tool_input.skill=$name matches a bare Trigger Skill row"
done

# Negative path: silent outside an SDD project (no docs/specs/)
TMP_NON_SDD=$(mktemp -d)
mkdir -p "$TMP_NON_SDD/.claude"
cat > "$TMP_NON_SDD/.claude/integrations.md" <<'EOF'
# Custom Integrations

| Trigger Skill | Custom Skill | Purpose |
|---|---|---|
| sdd-specify | jira-ticket | Create a Jira ticket |
EOF
INPUT=$(make_input "$TMP_NON_SDD" "sdd-specify")
OUTPUT=$(CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$INPUT")
assert_empty "$OUTPUT" "Negative path: silent outside an SDD project (no docs/specs/)"

rm -rf "$TMP" "$TMP_NON_SDD"
# 034 AC-2.2 to AC-2.4: running session-wrap through the Skill tool silences the Stop reminder
MARK_TMP=$(mktemp -d)
SDD_P="$MARK_TMP/sdd"; PLAIN_P="$MARK_TMP/plain"
mkdir -p "$SDD_P/docs/specs" "$PLAIN_P"
skill_run() { # <project> <session> <skill>
  TMPDIR="$MARK_TMP" CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$(jq -n --arg cwd "$1" --arg sid "$2" --arg skill "$3" \
    '{hook_event_name:"PostToolUse",session_id:$sid,cwd:$cwd,tool_name:"Skill",tool_input:{skill:$skill}}')"
}
stop_after() { # <session>
  printf '{"had_writes":true}' > "$MARK_TMP/sdd-state-$1.json"
  TMPDIR="$MARK_TMP" CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$PLUGIN_ROOT/scripts/hooks/stop.sh" <<< "$(jq -n --arg cwd "$SDD_P" --arg sid "$1" \
    '{hook_event_name:"Stop",session_id:$sid,cwd:$cwd}')"
}
for name in session-wrap sdd-superpowers:session-wrap; do
  sid="w-${name%%:*}"
  skill_run "$SDD_P" "$sid" "$name" > /dev/null
  assert_empty "$(stop_after "$sid")" "034 AC-2.2: after ${name}: Stop prints nothing"
done
skill_run "$SDD_P" other sdd-superpowers:sdd-review > /dev/null
assert_contains "$(stop_after other)" "session-wrap" "034 AC-2.3: after another skill: reminder sent"
skill_run "$PLAIN_P" plain session-wrap > /dev/null
assert_eq "$([[ -e "$MARK_TMP/sdd-stop-reminded-plain" ]] && echo marked || echo none)" "none" "034 AC-2.4: non-SDD project: no marker"
assert_eq "$(find "$SDD_P" -type f | wc -l | tr -d ' ')" "0" "034 contract: nothing written under the project"
rm -rf "$MARK_TMP"

# 034 review: remaining branches of the marker step
EDGE_TMP=$(mktemp -d)
EDGE_P="$EDGE_TMP/p"
mkdir -p "$EDGE_P/docs/specs" "$EDGE_P/.claude"
printf '| Trigger Skill | Custom Skill | Purpose |\n|---|---|---|\n| session-wrap | my:notify | tell |\n' > "$EDGE_P/.claude/integrations.md"
wrap_input() { # <session>
  jq -n --arg cwd "$EDGE_P" --arg sid "$1" '{hook_event_name:"PostToolUse",session_id:$sid,cwd:$cwd,tool_name:"Skill",tool_input:{skill:"session-wrap"}}'
}
OUT=$(TMPDIR="$EDGE_TMP" CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$(wrap_input both)")
assert_contains "$OUT" "my:notify" "034 contract: session-wrap still gets its integration offer"
assert_eq "$([[ -e "$EDGE_TMP/sdd-stop-reminded-both" ]] && echo marked || echo none)" "marked" "034 contract: and the marker is created"
TMPDIR="$EDGE_TMP" CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$(wrap_input "")" > /dev/null
assert_eq "$([[ -e "$EDGE_TMP/sdd-stop-reminded-" ]] && echo marked || echo none)" "none" "034 AC-2.1: no session_id: Skill hook creates no marker"
OUT=$(TMPDIR="$EDGE_TMP/missing" CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$(wrap_input ro)" 2>/dev/null); CODE=$?
assert_eq "$CODE" "0" "034 contract: unwritable TMPDIR: exit 0"
assert_contains "$OUT" "my:notify" "034 contract: unwritable TMPDIR: offer still printed"
assert_eq "$(unset TMPDIR; source "$PLUGIN_ROOT/scripts/lib/reminder.sh"; reminder_marker s1)" "/tmp/sdd-stop-reminded-s1" "034 contract: marker falls back to /tmp"
rm -rf "$EDGE_TMP"

summarize
