# scripts/lib/evidence.sh — source only.
#   evidence_status <repo> <spec_dir> [ref]   reads <spec_dir>/evidence.md from the working copy, or from <ref>'s
#                                             tree via git show; exit 0 iff a line equals "**Status:** PASS"; else
#                                             exit 1 with stderr "no evidence.md" | "Status FAIL" | "no Status line"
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
  if grep -qxF '**Status:** PASS' <<<"${content}"; then return 0; fi
  if grep -qE '^\*\*Status:\*\*' <<<"${content}"; then echo "Status FAIL" >&2; else echo "no Status line" >&2; fi
  return 1
}
