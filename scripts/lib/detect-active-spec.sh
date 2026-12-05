#!/usr/bin/env bash
# Shared library: source this file — do not execute directly
# Provides:
#   detect_sdd_project <cwd>  — exits 0 if docs/specs/ exists, non-zero otherwise
#   spec_dir_for_source <cwd> <source-ref>
#                             — prints the repo-relative docs/specs/<digits>-* dir found in the
#                               SOURCE commit's tree (not the working tree) for a ref named
#                               [<prefix>/]<digits>-<rest> or <prefix>/TICKET-<slug> (matched by slug); empty if the ref is unresolvable,
#                               starts with "-", or no such dir exists; always exits 0;
#                               the ref string is treated as data and never evaluated
#   active_spec_strict <cwd>  — prints the docs/specs/<NNN>-* dir matching the current branch
#                               (same names as spec_dir_for_source); empty if none, no number, detached, or no
#                               repo; always exits 0; no mtime fallback (used by the hooks and the CLI)

detect_sdd_project() {
  local cwd="${1:-${CWD:-$PWD}}"
  [[ -d "${cwd}/docs/specs" ]]
}

# _spec_glob <branch>: sets SPEC_NUM or SPEC_SLUG from NNN-slug, <type>/NNN-slug or <type>/TICKET-slug.
_spec_glob() {
  local name="${1##*/}" ticket_re='^[A-Z]+-[0-9]+-([a-z0-9-]+)$'
  SPEC_NUM="${name%%[^0-9]*}"
  SPEC_SLUG=""
  if [[ "$1" == */* && "${name}" =~ ${ticket_re} ]]; then SPEC_SLUG="${BASH_REMATCH[1]}"; fi
}

# _spec_name_matches <spec-dir-name>: true for the branch last given to _spec_glob.
_spec_name_matches() {
  if [[ -n "${SPEC_NUM}" ]]; then [[ "$1" == "${SPEC_NUM}-"* ]]; return; fi
  [[ -n "${SPEC_SLUG}" && "$1" =~ ^[0-9]+-(.+)$ && "${BASH_REMATCH[1]}" == "${SPEC_SLUG}" ]]
}

spec_dir_for_source() {
  local cwd="${1:-${CWD:-$PWD}}"
  local source_ref="${2:-}"
  local sha line

  [[ -n "${source_ref}" && "${source_ref}" != -* ]] || return 0
  _spec_glob "${source_ref}"
  [[ -n "${SPEC_NUM}${SPEC_SLUG}" ]] || return 0

  sha=$(git -C "${cwd}" rev-parse --verify --quiet "${source_ref}^{commit}" 2>/dev/null) || return 0
  [[ -n "${sha}" ]] || return 0

  while IFS= read -r line; do
    if _spec_name_matches "${line##*/}"; then
      echo "${line}"
      return 0
    fi
  done < <(git -C "${cwd}" ls-tree -d --name-only "${sha}" -- docs/specs/ 2>/dev/null || true)
  return 0
}

active_spec_strict() {
  local cwd="${1:-${CWD:-$PWD}}"
  local branch d name
  branch=$(git -C "${cwd}" symbolic-ref -q --short HEAD 2>/dev/null || true)
  _spec_glob "${branch}"
  [[ -n "${SPEC_NUM}${SPEC_SLUG}" ]] || return 0
  for d in "${cwd}/docs/specs/"*/; do
    name="${d%/}"; name="${name##*/}"
    if [[ -d "${d}" ]] && _spec_name_matches "${name}"; then
      echo "${d%/}"
      return 0
    fi
  done
  return 0
}
