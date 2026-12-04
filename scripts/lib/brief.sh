# scripts/lib/brief.sh — source only.
#   main_root <cwd>                prints the absolute parent of `git rev-parse --path-format=absolute --git-common-dir`
#   brief_write <plan> <task_id>   writes <main_root>/.sdd/<NNN-slug>/briefs/<id>.md (Global Constraints + the
#                                  "### Task <id>:" section up to the next ### or ## heading), creates reports/,
#                                  deletes reports/<id>.md, prints "brief: <path>" and "report: <path>"; exit 1 if
#                                  the plan or task is missing (nothing written)
main_root() {
  local cwd="${1:-.}" common
  common=$(git -C "${cwd}" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || return 1
  dirname "${common}"
}

# brief_section <plan> <heading-prefix> <stop-regex>: heading line through the line before the next stop heading.
brief_section() {
  awk -v h="$2" -v stop="$3" 'index($0,h)==1{f=1; print; next} f&&$0~stop{exit} f' "$1"
}

brief_write() {
  local plan="${1:-}" task_id="${2:-}" root spec_dir dir gc task
  if [[ ! -f "${plan}" ]]; then
    echo "sdd brief: plan not found: ${plan}" >&2
    return 1
  fi
  gc=$(brief_section "${plan}" "## Global Constraints" '^## ')
  task=$(brief_section "${plan}" "### Task ${task_id}:" '^##+ ')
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
  printf '%s\n\n%s\n' "${gc}" "${task}" > "${dir}/briefs/${task_id}.md"
  rm -f "${dir}/reports/${task_id}.md"
  echo "brief: ${dir}/briefs/${task_id}.md"
  echo "report: ${dir}/reports/${task_id}.md"
}
