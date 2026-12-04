#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')
CWD="${CWD:-$PWD}"
AGENT_TYPE=$(echo "$INPUT" | jq -r '.agent_type // empty')
# Only SDD agents get the spec context; an absent agent_type behaves as before.
agent_re='^(sdd-superpowers:)?(implementer|spec-challenger|code-reviewer)$'
[[ -z "${AGENT_TYPE}" || "${AGENT_TYPE}" =~ ${agent_re} ]] || exit 0

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/detect-active-spec.sh"
source "${SCRIPT_DIR}/../lib/progress.sh"

detect_sdd_project "$CWD" || exit 0

ACTIVE_SPEC_DIR=$(detect_active_spec "$CWD")
[[ -n "$ACTIVE_SPEC_DIR" ]] || exit 0

PROGRESS_FILE=$(progress_file "${ACTIVE_SPEC_DIR}" || true)
PHASE_LINE=""
HANDOFF_LINE=""
if [[ -n "${PROGRESS_FILE}" ]]; then
  PHASE_LINE=$(progress_last_phase "${PROGRESS_FILE}" || true)
  HANDOFF_LINE=$(progress_last_handoff "${PROGRESS_FILE}" || true)
fi
PROGRESS_LINES="${PHASE_LINE:-Phase: none}
${HANDOFF_LINE:-Handoff: none}"

emit_context() {
  jq -n --arg ctx "$1" '{
    hookSpecificOutput: {
      hookEventName: "SubagentStart",
      additionalContext: $ctx
    }
  }'
}

if [[ ! -f "${ACTIVE_SPEC_DIR}/spec.md" ]]; then
  if [[ -n "${PHASE_LINE}" || -n "${HANDOFF_LINE}" ]]; then
    emit_context "=== Active SDD Spec ===
Path: ${ACTIVE_SPEC_DIR}

${PROGRESS_LINES}"
  fi
  exit 0
fi

SPEC_TITLE=$(grep '^# ' "${ACTIVE_SPEC_DIR}/spec.md" | head -1 | sed 's/^# //')

OBJECTIVE=$(awk '/^## (Objective|Problem Statement)/{p=1; count=0; next}
                 p && /^## /{exit}
                 p && count < 10 {print; count++}' \
                 "${ACTIVE_SPEC_DIR}/spec.md")

CONTEXT="=== Active SDD Spec ===
Title: ${SPEC_TITLE}
Path: ${ACTIVE_SPEC_DIR}/spec.md

${OBJECTIVE}

${PROGRESS_LINES}"

emit_context "$CONTEXT"
