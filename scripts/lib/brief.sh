# scripts/lib/brief.sh — source only.
#   main_root <cwd>                prints the absolute parent of `git rev-parse --path-format=absolute --git-common-dir`
#   brief_write <plan> <task_id>   writes <main_root>/.sdd/<NNN-slug>/briefs/<id>.md (Global Constraints + the
#                                  "### Task <id>:" section up to the next ## or ### heading outside a code fence), creates reports/,
#                                  deletes reports/<id>.md, prints "brief: <abs path>" and "report: .sdd/<NNN-slug>/reports/<id>.md"
#                                  (relative to the implementer's working root: its worktree, or the main checkout); exit 1 if
#                                  the plan or task is missing (nothing written)
main_root() {
  local cwd="${1:-.}" common
  common=$(git -C "${cwd}" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || return 1
  dirname "${common}"
}

# brief_section <plan> <heading-prefix>: heading line through the line before the next `##` or `###` heading that is
# outside a fenced code block. `####`+ headings and fenced lines stay inside the section.
brief_section() {
  awk -v h="$2" '
    /^```/ { fence = !fence }
    !f { if (index($0, h) == 1) { f = 1; print } ; next }
    !fence && /^##(#)? / { exit }
    { print }' "$1"
}

brief_write() {
  local plan="${1:-}" task_id="${2:-}" root spec_dir dir gc task
  if [[ ! -f "${plan}" ]]; then
    echo "sdd brief: plan not found: ${plan}" >&2
    return 1
  fi
  gc=$(brief_section "${plan}" "## Global Constraints")
  task=$(brief_section "${plan}" "### Task ${task_id}:")
  if [[ -z "${task}" ]]; then
    echo "sdd brief: task ${task_id} not found in ${plan}" >&2
    return 1
  fi
  root=$(main_root "$(dirname "${plan}")") || {
    echo "sdd brief: not inside a git repository" >&2
    return 1
  }
  spec_dir=$(basename "$(cd "$(dirname "${plan}")" && pwd)")
  dir="${root}/.sdd/${spec_dir}"
  mkdir -p "${dir}/briefs" "${dir}/reports"
  { [[ -z "${gc}" ]] || printf '%s\n\n' "${gc}"; printf '%s\n' "${task}"; } > "${dir}/briefs/${task_id}.md"
  rm -f "${dir}/reports/${task_id}.md"
  echo "brief: ${dir}/briefs/${task_id}.md"
  echo "report: .sdd/${spec_dir}/reports/${task_id}.md"
}
