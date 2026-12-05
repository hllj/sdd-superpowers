#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')
CWD="${CWD:-$PWD}"
SESSION_ID=$(echo "$INPUT" | jq -r '.session_id // empty')

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/detect-active-spec.sh"
source "${SCRIPT_DIR}/../lib/progress.sh"
source "${SCRIPT_DIR}/../lib/reminder.sh"

detect_sdd_project "$CWD" || exit 0

# Already continuing because of a Stop hook: stay quiet and leave the state for the next turn.
[[ "$(echo "$INPUT" | jq -r '.stop_hook_active // false')" != "true" ]] || exit 0

STATE_FILE="${TMPDIR:-/tmp}/sdd-state-${SESSION_ID}.json"
REMINDED_FILE=$(reminder_marker "${SESSION_ID}")
HAD_WRITES=false

if [ -f "$STATE_FILE" ]; then
  HAD_WRITES=$(jq -r '.had_writes // false' "$STATE_FILE" 2>/dev/null || echo "false")
  rm -f "$STATE_FILE" 2>/dev/null || true
fi

[[ "$HAD_WRITES" = "true" ]] || exit 0
# The reminder costs a model turn, so send it once per session; with no session id that cannot be kept.
[[ -n "${SESSION_ID}" ]] || exit 0
[[ ! -e "$REMINDED_FILE" ]] || exit 0

MESSAGE=$'SDD reminder. If the work is finished, invoke session-wrap to capture memory and lessons:\n  - feedback: approach corrections or validations received this session?\n  - project: status, goal, or deadline changes?\n  - user: new preferences or expertise observed?\n  - reference: external resources encountered?\n\nVerification: run verification-before-completion before claiming any work is done. If the work is not finished, carry on and ignore this.'

# Spec 031: remind about a Handoff when the active spec has unfinished progress.
SPEC_DIR=$(active_spec_strict "$CWD" 2>/dev/null || true)
if [[ -n "${SPEC_DIR}" ]]; then
  PROGRESS=$(progress_file "${SPEC_DIR}" 2>/dev/null || true)
  if [[ -n "${PROGRESS}" ]] && ! progress_is_finished "${PROGRESS}"; then
    MESSAGE+=$'\n\nIf work on the active spec continues next session, append a Handoff via session-wrap.'
  fi
fi

touch "$REMINDED_FILE" 2>/dev/null || true
# additionalContext reaches the model; systemMessage is only shown to the user.
jq -n --arg msg "${MESSAGE}" '{hookSpecificOutput: {hookEventName: "Stop", additionalContext: $msg}}'
