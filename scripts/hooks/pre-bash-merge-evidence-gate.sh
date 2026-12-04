#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
CWD=$(echo "${INPUT}" | jq -r '.cwd // empty')
CWD="${CWD:-$PWD}"
COMMAND=$(echo "${INPUT}" | jq -r '.tool_input.command // empty')

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/lib/detect-active-spec.sh"

detect_sdd_project "${CWD}" || exit 0

deny() {
  jq -n --arg reason "$1" '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: $reason
    }
  }'
  exit 0
}

# Only `git merge ...` invocations are gated
MERGE_RE='(^|[;&|[:space:]])git[[:space:]]+merge[[:space:]]'
[[ "${COMMAND}" =~ ${MERGE_RE} ]] || exit 0

# Only gate merges performed while HEAD is main/master
HEAD_BRANCH=$(git -C "${CWD}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)
[[ "${HEAD_BRANCH}" == "main" || "${HEAD_BRANCH}" == "master" ]] || exit 0

# Source = last non-option token after "git merge". Plain string, never executed.
REST="${COMMAND#*"${BASH_REMATCH[0]}"}"
SOURCE=""
TOKENS=()
# Intentional word-splitting via read -ra (no globbing, no evaluation)
read -ra TOKENS <<< "${REST}" || true
for tok in "${TOKENS[@]+"${TOKENS[@]}"}"; do
  [[ "${tok}" == -* ]] && continue
  SOURCE="${tok}"
done
SOURCE="${SOURCE#[\'\"]}"
SOURCE="${SOURCE%[\'\"]}"
[[ -n "${SOURCE}" ]] || exit 0

SPEC_DIR=$(spec_dir_for_branch "${CWD}" "${SOURCE}")
[[ -n "${SPEC_DIR}" ]] || exit 0

SPEC_NAME=$(basename "${SPEC_DIR}")
SPEC_NUM="${SPEC_NAME%%-*}"
(( 10#${SPEC_NUM} >= 30 )) || exit 0

if [[ -f "${SPEC_DIR}/evidence.md" ]] && grep -qxF '**Status:** PASS' "${SPEC_DIR}/evidence.md"; then
  exit 0
fi

deny "SDD Gate: docs/specs/${SPEC_NAME}/evidence.md is missing or its Status is not PASS. Run sdd-review (which writes evidence.md) and get **Status:** PASS before merging; see finishing-a-development-branch."
