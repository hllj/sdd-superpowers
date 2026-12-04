#!/usr/bin/env bash
# tests/cli/test_sdd_brief.sh — `sdd brief <plan> <task-id>` (spec 032 T3)
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

echo "--- test_sdd_brief.sh ---"

PLAN_REL="docs/specs/032-feat/plan.md"
# repo_with_plan: master repo with the plan fixture committed at docs/specs/032-feat/plan.md.
repo_with_plan() {
  new_repo
  mkdir -p "${REPO}/docs/specs/032-feat"
  cp "${FIX}/plan_ok.md" "${REPO}/${PLAN_REL}"
  g add -A; g commit -q -m plan
  SDD_CWD="${REPO}"
  ROOT_REAL=$(cd "${REPO}" && pwd -P)
}
# section <file> <heading-prefix> <stop-regex>: heading line through the line before the next stop heading.
section() { awk -v h="$2" -v stop="$3" 'index($0,h)==1{f=1; print; next} f&&$0~stop{exit} f' "$1"; }
nonblank() { grep -v '^[[:space:]]*$'; }

repo_with_plan
run_sdd brief "${PLAN_REL}" T3
BRIEF="${ROOT_REAL}/.sdd/032-feat/briefs/T3.md"
REPORT="${ROOT_REAL}/.sdd/032-feat/reports/T3.md"
REPORT_REL=".sdd/032-feat/reports/T3.md"  # relative to the implementer's working root (worktree or main checkout)

# --- Brief Output Format and absolute paths keyed by the spec dir
assert_eq "${CODE}" "0" "paths keyed by spec dir and absolute: exit 0"
assert_eq "${OUT}" "brief: ${BRIEF}"$'\n'"report: ${REPORT_REL}" "paths keyed by spec dir: brief absolute, report relative to the implementer root"
assert_eq "$([[ -f "${BRIEF}" ]] && echo file || echo missing)" "file" "paths keyed by spec dir and absolute: brief written"
assert_eq "$([[ -d "${ROOT_REAL}/.sdd/032-feat/reports" ]] && echo dir || echo missing)" "dir" "paths keyed by spec dir and absolute: reports/ created"

# --- brief content: Global Constraints and the task section only, verbatim
EXPECTED=$({ section "${FIX}/plan_ok.md" "## Global Constraints" '^## '; section "${FIX}/plan_ok.md" "### Task T3:" '^##+ '; } | nonblank)
assert_eq "$(nonblank < "${BRIEF}" 2>/dev/null)" "${EXPECTED}" "brief contains Global Constraints and task section only"
CONTENT=$(cat "${BRIEF}" 2>/dev/null)
assert_has "${CONTENT}" "GC-MARKER-TWO" "brief: Global Constraints present"
assert_has "${CONTENT}" "T3-ONLY-MARKER" "brief: task section present"
assert_lacks "${CONTENT}" "T1-ONLY-MARKER" "brief: other tasks absent"
assert_lacks "${CONTENT}" "T2-ONLY-MARKER" "brief: next task absent (section stops at the next ### heading)"
assert_lacks "${CONTENT}" "CONTEXT-ONLY-MARKER" "brief: Context section absent"
assert_lacks "${CONTENT}" "WAVE2-ONLY-MARKER" "brief: later ## section absent (task section stops at the next ## heading)"
assert_lacks "${CONTENT}" "Review Focus" "brief: Review Focus absent"
run_sdd brief "${PLAN_REL}" T1
assert_has "$(cat "${ROOT_REAL}/.sdd/032-feat/briefs/T1.md" 2>/dev/null)" "T1-ONLY-MARKER" "a different task id gives that task's brief"

# --- old report deleted, other reports kept
mkdir -p "${ROOT_REAL}/.sdd/032-feat/reports"
echo stale > "${REPORT}"; echo keep > "${ROOT_REAL}/.sdd/032-feat/reports/T1.md"
run_sdd brief "${PLAN_REL}" T3
assert_eq "$([[ -e "${REPORT}" ]] && echo present || echo deleted)" "deleted" "old report deleted"
assert_eq "$(cat "${ROOT_REAL}/.sdd/032-feat/reports/T1.md")" "keep" "old report deleted: another task's report is kept"

# --- inside a linked worktree: writes to the main checkout
repo_with_plan
WT="${TMP}-wt"; CLI_TMPS+=("${WT}")
g worktree add -q -b wt-branch "${WT}"
SDD_CWD="${WT}" run_sdd brief "${PLAN_REL}" T3
assert_eq "${CODE}" "0" "run inside linked worktree writes to main checkout: exit 0"
assert_eq "$([[ -f "${ROOT_REAL}/.sdd/032-feat/briefs/T3.md" ]] && echo main || echo none)" "main" "run inside linked worktree writes to main checkout"
assert_eq "$([[ -e "${WT}/.sdd" ]] && echo worktree || echo clean)" "clean" "run inside linked worktree: nothing written under the worktree"
assert_has "${OUT}" "brief: ${ROOT_REAL}/.sdd/" "run inside linked worktree: printed path is under the main checkout"

# --- failures write nothing
repo_with_plan
run_sdd brief "${PLAN_REL}" T9
assert_eq "${CODE}" "1" "unknown task → exit 1, nothing written: exit 1"
assert_has "${ERR}" "T9" "unknown task → exit 1, nothing written: names the task"
assert_eq "$([[ -e "${ROOT_REAL}/.sdd" ]] && echo written || echo clean)" "clean" "unknown task → exit 1, nothing written"
run_sdd brief "docs/specs/032-feat/no-such-plan.md" T3
assert_eq "${CODE}" "1" "missing plan → exit 1"
assert_has "${ERR}" "no-such-plan.md" "missing plan → exit 1: names the plan"
assert_eq "$([[ -e "${ROOT_REAL}/.sdd" ]] && echo written || echo clean)" "clean" "missing plan → exit 1: nothing written"
run_sdd brief "${PLAN_REL}" 'T3; touch pwned'
assert_eq "$([[ -e "${REPO}/pwned" || -e "${SDD_CWD}/pwned" ]] && echo executed || echo data)" "data" "task id is data, never executed"
run_sdd brief "${PLAN_REL}"
assert_eq "${CODE}" "2" "usage error: missing task id exits 2"

# --- boundaries: H4+ headings and fenced `## ` lines stay inside the task; a plan without Global Constraints
new_repo; mkdir -p "${REPO}/docs/specs/032-feat"; cp "${FIX}/plan_h4_fence.md" "${REPO}/${PLAN_REL}"
g add -A; g commit -q -m plan; SDD_CWD="${REPO}"; ROOT_REAL=$(cd "${REPO}" && pwd -P)
run_sdd brief "${PLAN_REL}" T1
CONTENT=$(cat "${ROOT_REAL}/.sdd/032-feat/briefs/T1.md" 2>/dev/null)
assert_has "${CONTENT}" "H4-SUBSECTION-MARKER" "task section keeps an #### subsection"
assert_has "${CONTENT}" "FENCED-H2-MARKER" "task section keeps a fenced ## line"
assert_has "${CONTENT}" "FENCED-H3-MARKER" "task section keeps a fenced ### line"
assert_has "${CONTENT}" "AFTER-FENCE-MARKER" "task section continues after the fence"
assert_lacks "${CONTENT}" "T2-ONLY-MARKER" "task section still ends at the next ### heading outside a fence"
assert_lacks "${CONTENT}" "WAVE2-ONLY-MARKER" "task section still ends at the next ## heading outside a fence"
assert_eq "$(printf '%s\n' "${CONTENT}" | head -n 1)" "### Task T1: Task with subsections" "no Global Constraints: brief starts at the task heading"
assert_eq "$(printf '%s\n' "${CONTENT}" | grep -c 'Global Constraints')" "0" "no Global Constraints: brief has only the task section"

summarize
