#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')
CWD="${CWD:-$PWD}"
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/detect-active-spec.sh"
source "${SCRIPT_DIR}/../lib/lint.sh"

detect_sdd_project "$CWD" || exit 0

# Resolve bare relative paths against CWD so file existence checks work correctly
case "$FILE_PATH" in
  /*) ;;
  *) FILE_PATH="${CWD}/${FILE_PATH}" ;;
esac

case "$FILE_PATH" in
  .claude/memory/*.md|*/.claude/memory/*.md) ;;
  *) exit 0 ;;
esac

case "$FILE_PATH" in
  .claude/memory/foundation.md|*/.claude/memory/foundation.md|\
  .claude/memory/MEMORY.md|*/.claude/memory/MEMORY.md|\
  .claude/memory/steering/*.md|*/.claude/memory/steering/*.md) exit 0 ;;
esac

[[ -f "$FILE_PATH" ]] || exit 0

ISSUES=""
while IFS= read -r line; do
  [[ -n "${line}" ]] && ISSUES="${ISSUES}\n- ${line}"
done < <(SDD_CWD="${CWD}" lint_memory "${FILE_PATH}" || true)

[[ -n "$ISSUES" ]] || exit 0

jq -n --arg issues "$(printf '%b' "$ISSUES")" '{
  hookSpecificOutput: {
    hookEventName: "PostToolUse",
    additionalContext: ("Memory file validation issues:\n" + $issues +
      "\n\nFix these before the session ends.")
  }
}'
