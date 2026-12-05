#!/usr/bin/env bash
set -euo pipefail
INPUT=$(cat)
CWD=$(echo "${INPUT}" | jq -r '.cwd // empty')
CWD="${CWD:-$PWD}"
COMMAND=$(echo "${INPUT}" | jq -r '.tool_input.command // empty')
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/detect-active-spec.sh"
source "${SCRIPT_DIR}/../lib/shell-words.sh"
source "${SCRIPT_DIR}/../lib/evidence.sh"
source "${SCRIPT_DIR}/../lib/merge-gate.sh"
detect_sdd_project "${CWD}" || exit 0
[[ "${COMMAND}" == *merge* || "${COMMAND}" == *pull* ]] || exit 0   # cheap pre-filter
deny() {
  jq -n --arg reason "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $reason}}'
  exit 0
}
shell_words "${COMMAND}"
seg=()
for tok in "${SHELL_WORDS[@]}"; do
  if [[ "${tok}" == "${SHELL_WORDS_SEP}" ]]; then (( ${#seg[@]} > 0 )) && merge_gate_segment "${seg[@]}"; seg=()
  else seg+=("${tok}"); fi
done
exit 0
