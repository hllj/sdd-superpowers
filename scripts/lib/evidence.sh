# scripts/lib/evidence.sh — source only.
#   evidence_status <repo> <spec_dir> [ref]   reads <spec_dir>/evidence.md from the working copy, or from <ref>'s
#                                             tree via git show; exit 0 iff a line equals "**Status:** PASS"
#                                             (with a ref, **SHA:** must also still cover it); else
#                                             exit 1 with stderr "no evidence.md" | "Status FAIL" | "no Status line"
# PASS covers the commit named in **SHA:**; later commits may only touch bookkeeping.
_evidence_sha_current() {
  local repo="$1" rel="$2" ref="$3" content="$4" sha changed path
  sha=$(tr -d '\r' <<<"${content}" | sed -n 's/^\*\*SHA:\*\*[[:space:]]*//p' | head -n 1)
  [[ "${sha}" =~ ^[0-9a-f]{7,40}$ ]] || { echo "no SHA line" >&2; return 1; }
  git -C "${repo}" merge-base --is-ancestor "${sha}" "${ref}" 2>/dev/null || { echo "SHA ${sha} is not an ancestor of ${ref}" >&2; return 1; }
  changed=$(git -C "${repo}" -c core.quotePath=false diff --no-renames --name-only "${sha}" "${ref}" --) || { echo "cannot diff ${sha}" >&2; return 1; }
  while IFS= read -r path; do
    case "${path}" in
      ""|"${rel}"/*|docs/lessons/*|.claude/memory/*) ;;
      *) echo "${path} changed since the reviewed SHA ${sha}" >&2; return 1 ;;
    esac
  done <<<"${changed}"
  return 0
}

evidence_status() {
  local repo="$1" spec_dir="${2%/}" ref="${3:-}" rel content file
  if [[ "${spec_dir}" == /* ]]; then
    rel="${spec_dir#"${repo%/}"/}"
  else
    rel="${spec_dir#./}"
  fi
  if [[ -n "${ref}" ]]; then
    content=$(git -C "${repo}" show "${ref}:${rel}/evidence.md" 2>/dev/null) || { echo "no evidence.md" >&2; return 1; }
  else
    file="${repo}/${rel}/evidence.md"
    [[ -f "${file}" ]] || { echo "no evidence.md" >&2; return 1; }
    content=$(<"${file}")
  fi
  if grep -qxF '**Status:** PASS' <<<"${content}"; then
    [[ -n "${ref}" ]] || return 0
    _evidence_sha_current "${repo}" "${rel}" "${ref}" "${content}"
    return
  fi
  if grep -qE '^\*\*Status:\*\*' <<<"${content}"; then echo "Status FAIL" >&2; else echo "no Status line" >&2; fi
  return 1
}
