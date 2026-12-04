#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
CWD=$(echo "${INPUT}" | jq -r '.cwd // empty')
CWD="${CWD:-$PWD}"
COMMAND=$(echo "${INPUT}" | jq -r '.tool_input.command // empty')

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "${SCRIPT_DIR}/../lib/detect-active-spec.sh"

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

# Cheap pre-filter: only commands mentioning `git ... merge` need parsing
[[ "${COMMAND}" == *merge* ]] || exit 0

# Tokenize the command without evaluating anything. Quotes group words; unquoted
# ; | & > < ( ) ` and newlines end a command segment (marked by SEP).
SEP=$'\x01'
TOKS=()
tokenize() {
  local cmd="$1" cur="" has=0 q="" c i
  local digit_re='^[0-9]+$'
  flush() {
    if (( has )); then TOKS+=("${cur}"); fi
    cur=""; has=0
  }
  for (( i = 0; i < ${#cmd}; i++ )); do
    c="${cmd:i:1}"
    if [[ -n "${q}" ]]; then
      if [[ "${c}" == "${q}" ]]; then q=""; else cur+="${c}"; fi
      continue
    fi
    case "${c}" in
      "'"|'"') q="${c}"; has=1 ;;
      '\')     i=$(( i + 1 )); cur+="${cmd:i:1}"; has=1 ;;
      ' '|$'\t') flush ;;
      ';'|'|'|'&'|'<'|'>'|'('|')'|'`'|$'\n')
        # a bare fd number before a redirection (2>&1) is not a word
        if [[ ( "${c}" == ">" || "${c}" == "<" ) && "${cur}" =~ ${digit_re} ]]; then
          cur=""; has=0
        fi
        flush
        if (( ${#TOKS[@]} > 0 )) && [[ "${TOKS[${#TOKS[@]}-1]}" != "${SEP}" ]]; then TOKS+=("${SEP}"); fi ;;
      *) cur+="${c}"; has=1 ;;
    esac
  done
  flush
}
tokenize "${COMMAND}"
TOKS+=("${SEP}")

# Gate one merge head; denies (and exits) if it is a gated, un-evidenced source.
check_head() {
  local repo="$1" head="$2" spec_dir spec_name spec_num n show_out
  spec_dir=$(spec_dir_for_source "${repo}" "${head}")
  [[ -n "${spec_dir}" ]] || return 0

  spec_name="${spec_dir##*/}"
  spec_num="${spec_name%%-*}"
  n="${spec_num#"${spec_num%%[!0]*}"}"
  n="${n:-0}"
  (( ${#n} > 2 || 10#${n} >= 30 )) || return 0

  show_out=$(git -C "${repo}" show "${head}:${spec_dir}/evidence.md" 2>/dev/null || true)
  if grep -qxF '**Status:** PASS' <<< "${show_out}"; then
    return 0
  fi
  deny "SDD Gate: docs/specs/${spec_name}/evidence.md on ${head} is missing or its Status is not PASS. Run sdd-review (which writes evidence.md) and get **Status:** PASS committed on the feature branch before merging; see finishing-a-development-branch."
}

# Walk each command segment; handle `git [global opts] merge [opts] <heads...>`
check_segment() {
  local -a seg=("$@")
  local n=${#seg[@]} i=0 repo="${CWD}" tok head_branch
  local -a heads=()

  while (( i < n )) && [[ "${seg[i]##*/}" != "git" ]]; do i=$(( i + 1 )); done
  (( i < n )) || return 0
  i=$(( i + 1 ))
  # global options before the subcommand
  while (( i < n )) && [[ "${seg[i]}" == -* ]]; do
    case "${seg[i]}" in
      -C)
        i=$(( i + 1 ))
        if (( i < n )); then
          if [[ "${seg[i]}" == /* ]]; then repo="${seg[i]}"; else repo="${repo}/${seg[i]}"; fi
        fi ;;
      -c|--git-dir|--work-tree|--namespace) i=$(( i + 1 )) ;;
      *) ;;
    esac
    i=$(( i + 1 ))
  done
  (( i < n )) && [[ "${seg[i]}" == "merge" ]] || return 0
  i=$(( i + 1 ))

  local only_pos=0
  while (( i < n )); do
    tok="${seg[i]}"
    if (( only_pos )) || [[ "${tok}" != -* ]]; then
      heads+=("${tok}")
    elif [[ "${tok}" == "--" ]]; then
      only_pos=1
    else
      case "${tok}" in
        -m|-F|-s|-X|--strategy|--strategy-option|--message|--file|--cleanup|--into-name)
          i=$(( i + 1 )) ;;
      esac
    fi
    i=$(( i + 1 ))
  done
  (( ${#heads[@]} > 0 )) || return 0

  # Only gate merges performed while HEAD is main/master
  head_branch=$(git -C "${repo}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)
  [[ "${head_branch}" == "main" || "${head_branch}" == "master" ]] || return 0

  for head in "${heads[@]}"; do
    check_head "${repo}" "${head}"
  done
}

seg=()
for tok in "${TOKS[@]+"${TOKS[@]}"}"; do
  if [[ "${tok}" == "${SEP}" ]]; then
    (( ${#seg[@]} > 0 )) && check_segment "${seg[@]}"
    seg=()
  else
    seg+=("${tok}")
  fi
done
exit 0
