#!/usr/bin/env bash
# Shared library: source this file — do not execute directly
# Provides:
#   detect_sdd_project <cwd>  — exits 0 if docs/specs/ exists, non-zero otherwise
#   detect_active_spec <cwd>  — prints active spec dir path to stdout (empty if none found);
#                               always exits 0 regardless of match result
#   spec_dir_for_source <cwd> <source-ref>
#                             — prints the repo-relative docs/specs/<digits>-* dir found in the
#                               SOURCE commit's tree (not the working tree) for a ref named
#                               [<remote>/]<digits>-<rest>; empty if the ref is unresolvable,
#                               starts with "-", or no such dir exists; always exits 0;
#                               the ref string is treated as data and never evaluated
#   active_spec_strict <cwd>  — prints the docs/specs/<NNN>-* dir whose NNN equals the current
#                               branch's leading digits; empty if none, no number, detached, or no
#                               repo; always exits 0; no mtime fallback (used by the sdd CLI)

detect_sdd_project() {
  local cwd="${1:-${CWD:-$PWD}}"
  [[ -d "${cwd}/docs/specs" ]]
}

detect_active_spec() {
  local cwd="${1:-${CWD:-$PWD}}"
  local specs_dir="${cwd}/docs/specs"

  [[ -d "$specs_dir" ]] || return 0

  # Primary: match git branch NNN prefix against spec directory names
  local branch
  branch=$(git -C "$cwd" rev-parse --abbrev-ref HEAD 2>/dev/null || true)

  if [[ -n "$branch" ]]; then
    local spec_num
    spec_num="${branch%%[^0-9]*}"
    if [[ -n "$spec_num" ]]; then
      local matched=""
      for d in "${specs_dir}/${spec_num}-"*/; do
        [[ -d "$d" ]] && matched="${d%/}" && break
      done
      if [[ -n "$matched" ]]; then
        echo "$matched"
        return 0
      fi
    fi
  fi

  # Fallback: most recently modified spec directory (by directory mtime)
  local recent="" latest_time=0 mtime d
  while IFS= read -r -d '' d; do
    mtime=$(stat -c %Y "$d" 2>/dev/null || stat -f %m "$d" 2>/dev/null || echo 0)
    if [[ "$mtime" -gt "$latest_time" ]]; then
      latest_time="$mtime"
      recent="${d%/}"
    fi
  done < <(find "$specs_dir" -maxdepth 1 -mindepth 1 -type d -name '[0-9]*' -print0 2>/dev/null)
  echo "$recent"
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
