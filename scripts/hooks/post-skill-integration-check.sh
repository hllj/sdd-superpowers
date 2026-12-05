#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')
CWD="${CWD:-$PWD}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/detect-active-spec.sh"
source "${SCRIPT_DIR}/../lib/reminder.sh"

detect_sdd_project "$CWD" || exit 0

SKILL_NAME=$(echo "$INPUT" | jq -r '.tool_input.skill // .tool_input.skill_name // empty')
[[ -n "$SKILL_NAME" ]] || exit 0

# session-wrap is what the Stop reminder asks for, so running it settles the reminder.
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty')
if [[ -n "$SESSION_ID" && "${SKILL_NAME#sdd-superpowers:}" == "session-wrap" ]]; then
  touch "$(reminder_marker "$SESSION_ID")" 2>/dev/null || true
fi

MANIFEST="${CWD}/.claude/integrations.md"
[[ -f "$MANIFEST" ]] || exit 0

MATCHES=$(awk -F'|' -v skill="${SKILL_NAME#sdd-superpowers:}" '
  /^\|/ {
    col1=$2; gsub(/^[ \t]+|[ \t]+$/, "", col1)
    if (col1 == "" || col1 == "Trigger Skill" || col1 ~ /^-+$/) next
    if (NF < 5) next
    col2=$3; gsub(/^[ \t]+|[ \t]+$/, "", col2)
    col3=$4; gsub(/^[ \t]+|[ \t]+$/, "", col3)
    sub(/^sdd-superpowers:/, "", col1)
    if (col1 == skill) print col2 "\t" col3
  }
' "$MANIFEST")

[[ -n "$MATCHES" ]] || exit 0

CONTEXT="Custom integration(s) registered for '${SKILL_NAME}' in .claude/integrations.md — announce and confirm with the user before invoking each one, individually:
"
while IFS=$'\t' read -r custom_skill purpose; do
  CONTEXT="${CONTEXT}
- Skill: ${custom_skill} — Purpose: ${purpose}"
done <<< "$MATCHES"

jq -n --arg ctx "$CONTEXT" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: $ctx
  }
}'
