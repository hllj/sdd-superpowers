#!/usr/bin/env bash
# Dogfood run for feature 032: drives bin/sdd and the 8 hooks against throwaway
# projects, the way an agent would during a real feature. Prints one result row
# per feature check. Usage: bash docs/specs/032-lean-plugin-rewrite/dogfood/scripted.sh
set -uo pipefail  # no -e: each failed check must be recorded as a FAIL row, not abort the run

PLUGIN="$(cd "$(dirname "$0")/../../../.." && pwd)"
SDD="${PLUGIN}/bin/sdd"
HOOKS="${PLUGIN}/scripts/hooks"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT
PASS=0
FAIL=0

row() { # row <project> <feature> <ok:0|1> <detail>
  local status="PASS"
  if [[ "$3" -ne 0 ]]; then status="FAIL"; FAIL=$((FAIL + 1)); else PASS=$((PASS + 1)); fi
  printf '| %s | %s | %s | %s |\n' "$1" "$2" "${status}" "$4"
}
check() { # check <project> <feature> <detail> <command…>
  local p="$1" f="$2" d="$3"; shift 3
  if "$@" >/dev/null 2>&1; then row "${p}" "${f}" 0 "${d}"; else row "${p}" "${f}" 1 "${d}"; fi
}
hook() { # hook <script> <json>
  printf '%s' "$2" | "${HOOKS}/$1"
}
new_repo() { # new_repo <dir> — SDD project on master with one commit
  mkdir -p "$1/docs/specs" "$1/.claude/memory/steering"
  git -C "$1" init -q -b master
  git -C "$1" config user.email dogfood@example.invalid
  git -C "$1" config user.name dogfood
  printf '# CLAUDE.md\n' > "$1/CLAUDE.md"
  printf -- '---\nscope: tech-stack\nloaded-by: sdd-plan, sdd-execute\n---\n# Tech\n' > "$1/.claude/memory/steering/tech-stack.md"
  printf '# Memory Index\n' > "$1/.claude/memory/MEMORY.md"
  touch "$1/docs/specs/.gitkeep"
  git -C "$1" add -A && git -C "$1" commit -q -m init
}

echo '| Project | Feature | Result | Detail |'
echo '|---|---|---|---|'

# ---------------------------------------------------------------- P1 todo-cli
P1="${TMP}/todo-cli"; new_repo "${P1}"; cd "${P1}"
p=todo-cli

out=$("${SDD}" status); [[ "${out}" == $'Spec: none\nPhase: none\nHandoff: none\nNext: none' ]]
row $p "status on master, no feature" $? "Spec: none, exit 0"

dir=$("${SDD}" new add-json-flag)
[[ "${dir}" == "docs/specs/001-add-json-flag" && "$(git branch --show-current)" == "001-add-json-flag" ]]
row $p "new creates spec dir and branch" $? "${dir} on $(git branch --show-current)"
[[ "$(cat "${dir}/progress.md")" == "# SDD progress — spec: docs/specs/001-add-json-flag/" ]]
row $p "new writes identity line only" $? "identity line"
[[ "$(git rev-list --count HEAD)" == 1 ]]; row $p "new makes no commit" $? "1 commit"

out=$("${SDD}" status | tail -1); [[ "${out}" == "Next: unknown" ]]
row $p "status right after new" $? "${out}"

"${SDD}" progress add "${dir}" "Phase: specify — started — 2026-12-05"
out=$("${SDD}" status | tail -1); [[ "${out}" == "Next: sdd-specify" ]]
row $p "status mid-specify resumes specify" $? "${out}"

err=$("${SDD}" progress add "${dir}" "Phase: specify — started — 2026-12-05" 2>&1 >/dev/null)
[[ "${err}" == *"skipped: duplicate started"* && $(grep -c '^Phase:' "${dir}/progress.md") -eq 1 ]]
row $p "duplicate started skipped" $? "notice on stderr, 1 Phase line"

before=$(md5sum "${dir}/progress.md")
if "${SDD}" progress add "${dir}" "Final: done" 2>/dev/null; then rc=1; else rc=0; fi
[[ ${rc} -eq 0 && "$(md5sum "${dir}/progress.md")" == "${before}" ]]
row $p "bad progress line rejected, file untouched" $? "Final: prefix"

printf '# Feature 001\n\n**Status:** Draft\n**Type:** bounded\n\n## Problem Statement\n\nNo JSON output.\n' > "${dir}/spec.md"
"${SDD}" progress add "${dir}" "Phase: specify — complete — 2026-12-05"
out=$("${SDD}" status | tail -1); [[ "${out}" == "Next: sdd-execute (Native)" ]]
row $p "bounded spec routes to Native execute" $? "${out}"

plan_input=$(jq -n --arg c "${P1}" --arg f "${P1}/${dir}/plan.md" '{cwd:$c,tool_name:"Write",tool_input:{file_path:$f,content:"# Plan"}}')
out=$(hook pre-write-plan-gate.sh "${plan_input}")
[[ "$(jq -r .hookSpecificOutput.permissionDecision <<<"${out}")" == "deny" ]]
row $p "plan gate denies plan.md on Draft spec" $? "deny"
sed -i 's/\*\*Status:\*\* Draft/**Status:** Approved/' "${dir}/spec.md"
out=$(hook pre-write-plan-gate.sh "${plan_input}"); [[ -z "${out}" ]]
row $p "plan gate allows plan.md on Approved spec" $? "no output"

cat > "${dir}/plan.md" <<'EOF'
# Plan

## Global Constraints

- Bash only.

## Wave 0: Contracts and Stubs

### Task T1: Add --json flag

**Files:** export.sh
**Interfaces:** export_json
**Test cases:**
- "json flag prints JSON"

#### Notes

Keep output stable.

**Implements:** FR-1
**Depends on:** nothing
**Wave:** 0
EOF
check $p "lint plan accepts a valid plan" "exit 0" "${SDD}" lint plan "${dir}/plan.md"
brief=$("${SDD}" brief "${dir}/plan.md" T1 | sed -n 's/^brief: //p')
grep -q 'Bash only' "${brief}" && grep -q '#### Notes' "${brief}" && ! grep -q '# Plan' "${brief}"
row $p "brief has constraints and full task" $? "H4 kept, plan title dropped"

git worktree add -q "${TMP}/wt" -b t1-work 2>/dev/null
brief_wt=$(cd "${TMP}/wt" && "${SDD}" brief "${P1}/${dir}/plan.md" T1 | sed -n 's/^brief: //p')
[[ "${brief_wt}" == "${P1}/.sdd/001-add-json-flag/briefs/T1.md" ]]
row $p "brief from a worktree lands in main checkout" $? "${brief_wt#"${TMP}"/}"
git worktree remove --force "${TMP}/wt"

out=$("${SDD}" steering sdd-plan); [[ "${out}" == *"/.claude/memory/steering/tech-stack.md ==="* ]]
row $p "steering prints matching files" $? "tech-stack.md"
out=$("${SDD}" steering session-wrap); [[ -z "${out}" ]]; row $p "steering with no match is empty" $? "exit 0"

for agent in implementer sdd-superpowers:code-reviewer Explore; do
  out=$(hook subagent-start.sh "$(jq -n --arg c "${P1}" --arg a "${agent}" '{cwd:$c,agent_type:$a}')")
  if [[ "${agent}" == Explore ]]; then [[ -z "${out}" ]]; else [[ "${out}" == *"Active SDD Spec"* ]]; fi
  row $p "subagent-start for ${agent}" $? "$([[ -z "${out}" ]] && echo 'no context' || echo 'spec context')"
done

out=$(hook session-start.sh "$(jq -n --arg c "${P1}" '{cwd:$c,source:"startup"}')")
jq -r .hookSpecificOutput.additionalContext <<<"${out}" | grep -q 'Phase: specify — complete'
row $p "session-start injects current phase" $? "Phase: specify — complete"

printf '%s\n' "echo json" > export.sh; git add export.sh "${dir}/spec.md" "${dir}/plan.md" "${dir}/progress.md"
git commit -q -m "feat: Task T1 add json flag"
pkg=$("${SDD}" review-package "${dir}" master HEAD)
grep -q 'export.sh' "${pkg}"; row $p "review-package builds a package" $? "lists export.sh"

if "${SDD}" evidence-check "${dir}" 2>/dev/null; then rc=1; else rc=0; fi
row $p "evidence-check fails with no evidence.md" ${rc} "no evidence.md"
printf '# Evidence\n\n**Status:** PASS\n' > "${dir}/evidence.md"
check $p "evidence-check passes on working copy" "exit 0" "${SDD}" evidence-check "${dir}"
if "${SDD}" evidence-check "${dir}" --ref HEAD 2>/dev/null; then rc=1; else rc=0; fi
row $p "evidence-check --ref HEAD ignores uncommitted PASS" ${rc} "exit 1"

git checkout -q master
merge_in=$(jq -n --arg c "${P1}" '{cwd:$c,tool_name:"Bash",tool_input:{command:"cd . && git merge 001-add-json-flag"}}')
out=$(hook pre-bash-merge-evidence-gate.sh "${merge_in}")
[[ -z "${out}" ]]; row $p "merge gate ignores features below 030" $? "001 exempt"

# --------------------------------------------- P2 billing (feature numbers ≥030)
P2="${TMP}/billing"; new_repo "${P2}"; cd "${P2}"
p=billing
mkdir -p docs/specs/031-old && printf '# SDD progress — spec: docs/specs/031-old/\n' > docs/specs/031-old/progress.md
git add -A && git commit -q -m old
git branch 033-remote-only
dir=$("${SDD}" new invoices)
[[ "${dir}" == "docs/specs/034-invoices" ]]; row $p "new numbers past existing branches" $? "${dir}"
if "${SDD}" new invoices 2>/dev/null; then rc=1; else rc=0; fi
row $p "new refuses an existing slug" ${rc} "exit 1"
printf '# Feature\n\n**Status:** Approved\n' > "${dir}/spec.md"
"${SDD}" progress add "${dir}" "Phase: review — complete — 2026-12-05 — evidence FAIL"
out=$("${SDD}" status | tail -1); [[ "${out}" == "Next: sdd-execute" ]]
row $p "failed evidence routes back to execute" $? "${out}"
printf '# Evidence\n\n**Status:** FAIL\n' > "${dir}/evidence.md"
git add -A && git commit -q -m "feat: invoices"
git checkout -q master
merge_in=$(jq -n --arg c "${P2}" '{cwd:$c,tool_name:"Bash",tool_input:{command:"git status && git merge 034-invoices"}}')
out=$(hook pre-bash-merge-evidence-gate.sh "${merge_in}")
[[ "$(jq -r .hookSpecificOutput.permissionDecision <<<"${out}")" == "deny" ]]
row $p "merge gate denies chained merge with FAIL evidence" $? "deny"
git checkout -q 034-invoices
sed -i 's/FAIL/PASS/' "${dir}/evidence.md"
"${SDD}" progress add "${dir}" "Phase: review — complete — 2026-12-05 — evidence PASS"
"${SDD}" progress add "${dir}" "Phase: finish — complete — 2026-12-05"
git add -A && git commit -q -m "docs: evidence PASS"
check $p "evidence-check --ref HEAD after commit" "exit 0" "${SDD}" evidence-check "${dir}" --ref HEAD
out=$("${SDD}" status | tail -1); [[ "${out}" == "Next: none" ]]
row $p "finished feature has no next step" $? "${out}"
git checkout -q master
out=$(hook pre-bash-merge-evidence-gate.sh "${merge_in}"); [[ -z "${out}" ]]
row $p "merge gate allows merge with PASS evidence" $? "no output"

state_in=$(jq -n --arg c "${P2}" '{cwd:$c,session_id:"dogfood-1"}')
hook pre-write-edit-state.sh "${state_in}"
out=$(hook stop.sh "${state_in}"); [[ "$(jq -r .systemMessage <<<"${out}")" == *"session-wrap"* ]]
row $p "stop reminds session-wrap after writes" $? "systemMessage"
out=$(hook stop.sh "${state_in}"); [[ -z "${out}" ]]
row $p "stop silent with no writes" $? "no output"

printf -- '---\ndescription: d\nmetadata:\n  type: project\n---\nbody\n' > .claude/memory/bad_memory.md
mem_in=$(jq -n --arg c "${P2}" --arg f "${P2}/.claude/memory/bad_memory.md" '{cwd:$c,tool_name:"Write",tool_input:{file_path:$f}}')
out=$(hook post-write-memory-validate.sh "${mem_in}" || true)
[[ "${out}" == *"name"* ]]; row $p "memory hook flags missing name" $? "reports issue"
if "${SDD}" lint memory .claude/memory/bad_memory.md >/dev/null 2>&1; then rc=1; else rc=0; fi
row $p "lint memory flags missing name" ${rc} "exit 1"

printf '| Trigger Skill | Custom Skill | Purpose |\n|---|---|---|\n| sdd-specify | jira-ticket | file the story |\n' > .claude/integrations.md
out=$(hook post-skill-integration-check.sh "$(jq -n --arg c "${P2}" '{cwd:$c,tool_input:{skill_name:"sdd-specify"}}')")
[[ "${out}" == *"jira-ticket"* ]]; row $p "integration offer after sdd-specify" $? "jira-ticket"

# ------------------------------------------------ P3 plain repo (not SDD)
P3="${TMP}/plain"; mkdir -p "${P3}"; git -C "${P3}" init -q -b main; cd "${P3}"
p=plain-repo
out=$("${SDD}" status | head -1); [[ "${out}" == "Spec: none" ]]; row $p "status outside SDD project" $? "exit 0"
all_quiet=0
for h in session-start.sh subagent-start.sh stop.sh pre-write-plan-gate.sh pre-bash-merge-evidence-gate.sh; do
  out=$(hook "${h}" "$(jq -n --arg c "${P3}" '{cwd:$c,session_id:"x",agent_type:"implementer",tool_input:{command:"git merge x",file_path:"plan.md"}}')")
  [[ -z "${out}" ]] || all_quiet=1
done
row $p "every hook is a no-op outside SDD" ${all_quiet} "5 hooks checked"

echo
echo "Scripted total: ${PASS} passed, ${FAIL} failed"
[[ "${FAIL}" -eq 0 ]]
