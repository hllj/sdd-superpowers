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
detect_sdd_project "${CWD}" || exit 0
[[ "${COMMAND}" == *merge* ]] || exit 0   # cheap pre-filter
deny() {
  jq -n --arg reason "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $reason}}'
  exit 0
}
# Gate one merge head; denies (and exits) if it is a gated feature (>= 030) without PASS evidence on that head.
check_head() {
  local repo="$1" head="$2" spec_dir spec_name n
  spec_dir=$(spec_dir_for_source "${repo}" "${head}")
  [[ -n "${spec_dir}" ]] || return 0
  spec_name="${spec_dir##*/}"
  n="${spec_name%%-*}"; n="${n#"${n%%[!0]*}"}"; n="${n:-0}"
  (( ${#n} > 2 || 10#${n} >= 30 )) || return 0
  evidence_status "${repo}" "${spec_dir}" "${head}" >/dev/null 2>&1 && return 0
  deny "SDD Gate: docs/specs/${spec_name}/evidence.md on ${head} is missing or its Status is not PASS. Run sdd-review (which writes evidence.md) and get **Status:** PASS committed on the feature branch before merging; see finishing-a-development-branch."
}
check_segment() {
  local -a seg=("$@") heads=()
  local n=${#seg[@]} i=0 repo="${CWD}" tok only_pos=0 head_branch
  while (( i < n )) && [[ "${seg[i]##*/}" != "git" ]]; do i=$(( i + 1 )); done
  i=$(( i + 1 ))
  while (( i < n )) && [[ "${seg[i]}" == -* ]]; do   # global options before the subcommand
    case "${seg[i]}" in
      -C) i=$(( i + 1 )); if (( i < n )); then if [[ "${seg[i]}" == /* ]]; then repo="${seg[i]}"; else repo="${repo}/${seg[i]}"; fi; fi ;;
      -c|--git-dir|--work-tree|--namespace) i=$(( i + 1 )) ;;
    esac
    i=$(( i + 1 ))
  done
  (( i < n )) && [[ "${seg[i]}" == "merge" ]] || return 0
  for (( i = i + 1; i < n; i++ )); do
    tok="${seg[i]}"
    if (( only_pos )) || [[ "${tok}" != -* ]]; then heads+=("${tok}")
    elif [[ "${tok}" == "--" ]]; then only_pos=1
    else case "${tok}" in -m|-F|-s|-X|--strategy|--strategy-option|--message|--file|--cleanup|--into-name) i=$(( i + 1 )) ;; esac
    fi
  done
  (( ${#heads[@]} > 0 )) || return 0
  head_branch=$(git -C "${repo}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)
  [[ "${head_branch}" == "main" || "${head_branch}" == "master" ]] || return 0
  for tok in "${heads[@]}"; do check_head "${repo}" "${tok}"; done
}
shell_words "${COMMAND}"
seg=()
for tok in "${SHELL_WORDS[@]}"; do
  if [[ "${tok}" == "${SHELL_WORDS_SEP}" ]]; then (( ${#seg[@]} > 0 )) && check_segment "${seg[@]}"; seg=()
  else seg+=("${tok}"); fi
done
exit 0
