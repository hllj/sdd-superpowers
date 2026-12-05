# scripts/lib/merge-gate.sh — source only (after detect-active-spec.sh and evidence.sh).
#   merge_gate_segment <word>...   inspects one command segment; calls deny (defined by the caller) when it would
#                                  merge a feature branch into main/master without PASS evidence. Reads CWD.
#                                  Remembers `git checkout|switch` so later segments see the branch they run on.
#                                  Nothing is executed or evaluated.
GATE_REPO=""      # repo whose branch an earlier segment changed
GATE_BRANCH=""    # that branch

_gate_branch() {
  local repo="$1"
  if [[ "${repo}" == "${GATE_REPO}" ]]; then echo "${GATE_BRANCH}"; return 0; fi
  git -C "${repo}" rev-parse --abbrev-ref HEAD 2>/dev/null || true
}

_gate_on_main() {
  local branch
  branch=$(_gate_branch "$1")
  [[ "${branch}" == "main" || "${branch}" == "master" ]]
}

# Denies if <head> resolves to a feature spec without PASS evidence on that head.
_gate_head() {
  local repo="$1" head="$2" spec_dir reason
  spec_dir=$(spec_dir_for_source "${repo}" "${head}")
  [[ -n "${spec_dir}" ]] || return 0
  reason=$(evidence_status "${repo}" "${spec_dir}" "${head}" 2>&1) && return 0
  deny "SDD Gate: docs/specs/${spec_dir##*/}/evidence.md on ${head} does not allow a merge (${reason}). Run sdd-review (which writes evidence.md) and get **Status:** PASS committed on the feature branch before merging; see finishing-a-development-branch."
}

# git checkout|switch <args>: record the branch only when it clearly changes.
_gate_checkout() {
  local repo="$1" tok new=0
  shift
  for tok in "$@"; do
    if (( new )); then GATE_REPO="${repo}"; GATE_BRANCH="${tok}"; return 0; fi
    case "${tok}" in
      -b|-B|-c|-C|--orphan) new=1 ;;
      --) return 0 ;;
      -*) ;;
      *)
        if [[ "${tok}" == "main" || "${tok}" == "master" ]] ||
           git -C "${repo}" show-ref --verify --quiet "refs/heads/${tok}" 2>/dev/null; then
          GATE_REPO="${repo}"; GATE_BRANCH="${tok}"
        fi
        return 0 ;;
    esac
  done
}

_gate_merge() {
  local repo="$1" tok only_pos=0
  local -a heads=()
  shift
  while (( $# > 0 )); do
    tok="$1"; shift
    if (( only_pos )) || [[ "${tok}" != -* ]]; then heads+=("${tok}")
    elif [[ "${tok}" == "--" ]]; then only_pos=1
    else case "${tok}" in -m|-F|-s|-X|--strategy|--strategy-option|--message|--file|--cleanup|--into-name) (( $# > 0 )) && shift ;; esac
    fi
  done
  (( ${#heads[@]} > 0 )) || return 0
  _gate_on_main "${repo}" || return 0
  for tok in "${heads[@]}"; do _gate_head "${repo}" "${tok}"; done
}

# git pull [options] <remote> <refspec>...
_gate_pull() {
  local repo="$1" tok remote="" head
  shift
  _gate_on_main "${repo}" || return 0
  while (( $# > 0 )); do
    tok="$1"; shift
    case "${tok}" in
      -s|-X|--strategy|--strategy-option) (( $# > 0 )) && shift ;;
      -*) ;;
      *)
        if [[ -z "${remote}" ]]; then remote="${tok}"; continue; fi
        head="${tok%%:*}"
        if [[ "${remote}" != "." ]] && git -C "${repo}" rev-parse --verify --quiet "${remote}/${head}^{commit}" >/dev/null 2>&1; then
          head="${remote}/${head}"
        fi
        _gate_head "${repo}" "${head}" ;;
    esac
  done
}

# gh pr merge [<number>|<url>|<branch>]. No network: a number or URL cannot be resolved, so it is denied.
_gate_gh_merge() {
  local tok selector="" num_re='^#?[0-9]+$'
  while (( $# > 0 )); do
    tok="$1"; shift
    case "${tok}" in
      --disable-auto|--help|-h) return 0 ;;
      -b|--body|-F|--body-file|-t|--subject|-A|--author-email|--match-head-commit|-R|--repo) (( $# > 0 )) && shift ;;
      -*) ;;
      *) selector="${tok}" ;;
    esac
  done
  if [[ "${selector}" =~ ${num_re} || "${selector}" == *://* ]]; then
    deny "SDD Gate: cannot tell which branch '${selector}' merges. Run gh pr merge with the PR's branch name instead, so its evidence can be checked."
  fi
  selector="${selector##*:}"
  [[ -n "${selector}" ]] || selector=$(_gate_branch "${CWD}")
  if git -C "${CWD}" rev-parse --verify --quiet "origin/${selector}^{commit}" >/dev/null 2>&1; then
    selector="origin/${selector}"
  fi
  _gate_head "${CWD}" "${selector}"
}

merge_gate_segment() {
  local -a seg=("$@")
  local n=$# i=0 repo="${CWD}"
  while (( i < n )) && [[ "${seg[i]##*/}" != "git" && "${seg[i]##*/}" != "gh" ]]; do i=$(( i + 1 )); done
  (( i < n )) || return 0
  if [[ "${seg[i]##*/}" == "gh" ]]; then
    [[ "${seg[i+1]:-}" == "pr" && "${seg[i+2]:-}" == "merge" ]] || return 0
    _gate_gh_merge "${seg[@]:i+3}"
    return 0
  fi
  i=$(( i + 1 ))
  while (( i < n )) && [[ "${seg[i]}" == -* ]]; do   # global options before the subcommand
    case "${seg[i]}" in
      -C) i=$(( i + 1 )); if (( i < n )); then if [[ "${seg[i]}" == /* ]]; then repo="${seg[i]}"; else repo="${repo}/${seg[i]}"; fi; fi ;;
      -c|--git-dir|--work-tree|--namespace) i=$(( i + 1 )) ;;
    esac
    i=$(( i + 1 ))
  done
  (( i < n )) || return 0
  case "${seg[i]}" in
    checkout|switch) _gate_checkout "${repo}" "${seg[@]:i+1}" ;;
    merge) _gate_merge "${repo}" "${seg[@]:i+1}" ;;
    pull)  _gate_pull "${repo}" "${seg[@]:i+1}" ;;
  esac
  return 0
}
