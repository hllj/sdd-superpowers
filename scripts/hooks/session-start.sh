#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')
CWD="${CWD:-$PWD}"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/detect-active-spec.sh"
source "${SCRIPT_DIR}/../lib/progress.sh"

detect_sdd_project "$CWD" || exit 0

MAX_CHARS=8000
CONTEXT=""

append_section() {
  local label="$1" content="$2"
  [ -n "$content" ] || return 0
  CONTEXT="${CONTEXT}
=== ${label} ===
${content}"
}

if [ -f "${CWD}/.claude/memory/foundation.md" ]; then
  append_section ".claude/memory/foundation.md" "$(cat "${CWD}/.claude/memory/foundation.md")"
fi

ACTIVE_SPEC_DIR=$(active_spec_strict "$CWD")
PROGRESS_FILE=""
if [[ -n "$ACTIVE_SPEC_DIR" ]]; then
  PROGRESS_FILE=$(progress_file "$ACTIVE_SPEC_DIR" || true)
fi
if [[ -n "$PROGRESS_FILE" ]]; then
  append_section "Active spec progress: ${ACTIVE_SPEC_DIR}/progress.md" \
    "$(progress_section "$PROGRESS_FILE" 2000 || true)"
fi

if [ -f "${CWD}/.claude/memory/MEMORY.md" ]; then
  append_section ".claude/memory/MEMORY.md" "$(cat "${CWD}/.claude/memory/MEMORY.md")"
fi

if [ -n "$ACTIVE_SPEC_DIR" ] && [ -f "${ACTIVE_SPEC_DIR}/spec.md" ]; then
  append_section "Active spec: ${ACTIVE_SPEC_DIR}/spec.md (first 50 lines)" \
    "$(head -50 "${ACTIVE_SPEC_DIR}/spec.md")"
fi

[[ -n "$CONTEXT" ]] || exit 0

CONTEXT=$(printf '%s' "$CONTEXT" | head -c "$MAX_CHARS")

jq -n --arg ctx "$CONTEXT" '{
  hookSpecificOutput: {
    hookEventName: "SessionStart",
    additionalContext: $ctx
  }
}'
