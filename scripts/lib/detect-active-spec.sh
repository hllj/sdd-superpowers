#!/usr/bin/env bash
# Shared library: source this file — do not execute directly
# Provides:
#   detect_sdd_project <cwd>  — exits 0 if docs/specs/ exists, non-zero otherwise
#   spec_dir_for_source <cwd> <source-ref>
#                             — prints the repo-relative docs/specs/<digits>-* dir found in the
#                               SOURCE commit's tree (not the working tree) for a ref named
#                               [<remote>/]<digits>-<rest>; empty if the ref is unresolvable,
#                               starts with "-", or no such dir exists; always exits 0;
#                               the ref string is treated as data and never evaluated
#   active_spec_strict <cwd>  — prints the docs/specs/<NNN>-* dir whose NNN equals the current
#                               branch's leading digits; empty if none, no number, detached, or no
#                               repo; always exits 0; no mtime fallback (used by the hooks and the CLI)

detect_sdd_project() {
  local cwd="${1:-${CWD:-$PWD}}"
  [[ -d "${cwd}/docs/specs" ]]
}

spec_dir_for_source() {
  local cwd="${1:-${CWD:-$PWD}}"
  local source_ref="${2:-}"
  local name="${source_ref##*/}"
  local num_re='^([0-9]+)-'
  local sha line

  [[ -n "${source_ref}" && "${source_ref}" != -* ]] || return 0
  [[ "${name}" =~ ${num_re} ]] || return 0
  local num="${BASH_REMATCH[1]}"

  sha=$(git -C "${cwd}" rev-parse --verify --quiet "${source_ref}^{commit}" 2>/dev/null) || return 0
  [[ -n "${sha}" ]] || return 0

  while IFS= read -r line; do
    if [[ "${line}" == "docs/specs/${num}-"* ]]; then
      echo "${line}"
      return 0
    fi
  done < <(git -C "${cwd}" ls-tree -d --name-only "${sha}" -- docs/specs/ 2>/dev/null || true)
  return 0
}

active_spec_strict() {
  local cwd="${1:-${CWD:-$PWD}}"
  local branch spec_num d
  branch=$(git -C "${cwd}" symbolic-ref -q --short HEAD 2>/dev/null || true)
  spec_num="${branch%%[^0-9]*}"
  [[ -n "${spec_num}" ]] || return 0
  for d in "${cwd}/docs/specs/${spec_num}-"*/; do
    if [[ -d "${d}" ]]; then
      echo "${d%/}"
      return 0
    fi
  done
  return 0
}
