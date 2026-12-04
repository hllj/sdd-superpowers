#!/usr/bin/env bash
# tests/hooks/test_pipeline_contracts.sh — structural contracts for feature 030
set -uo pipefail  # intentionally omits -e: assertions run commands that may fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "--- test_pipeline_contracts.sh ---"

present() { if [[ -e "${ROOT}/$1" ]]; then assert_eq yes yes "$2"; else assert_eq missing present "$2"; fi; }
absent()  { if [[ -e "${ROOT}/$1" ]]; then assert_eq present absent "$2"; else assert_eq yes yes "$2"; fi; }
has()     { if grep -qE -- "$2" "${ROOT}/$1" 2>/dev/null; then assert_eq yes yes "$3"; else assert_eq "no match: $2" match "$3"; fi; }
lacks()   { if grep -qE -- "$2" "${ROOT}/$1" 2>/dev/null; then assert_eq "matched: $2" none "$3"; else assert_eq yes yes "$3"; fi; }
fm_model() { sed -n '2,/^---$/p' "${ROOT}/$1" 2>/dev/null | sed -n 's/^model:[[:space:]]*//p' | head -1; }

# Story 1 — contract-level plan template
T=skills/sdd-plan/template.md
has "$T" '^\*\*Spec:\*\*'             "AC-1.1: template header has Spec: path"
has "$T" '^\*\*Goal:\*\*'             "AC-1.1: template has Goal"
has "$T" '^## Global Constraints'      "AC-1.1: template has Global Constraints"
has "$T" '^## Review Focus'            "AC-1.1: template has Review Focus"
for f in Files Interfaces 'Test cases' Implements 'Depends on' Wave; do
  has "$T" "^\*\*${f}:\*\*"            "AC-1.2: task block declares ${f}"
done
outside=$(awk '/^## /{inw=($0 ~ /^## Wave 0/)} /^```/{ if(!inw) n++ } END{print n+0}' "${ROOT}/${T}" 2>/dev/null)
assert_eq "${outside:-x}" "0"          "AC-1.3: no fenced code outside Wave 0 in template"
has skills/sdd-plan/SKILL.md 'Parallel' "AC-1.5: handoff offers Parallel"
has skills/sdd-plan/SKILL.md 'Native'   "AC-1.5: handoff offers Native"
lacks skills/sdd-plan/SKILL.md 'code blocks required' "FR-1: full-code rule removed"
has tests/016-verify-skill-structure.sh 'Wave 0' "AC-1.6: structure lint checks fences outside Wave 0"

# Story 2/4/5 — execute
E=skills/sdd-execute/reference.md
has "$E" 'isolation: "worktree"'       "AC-2.3: worktree isolation per task"
has "$E" 'disjoint'                    "AC-2.1: file-set disjointness check"
has "$E" 'earlier wave'                "AC-2.1: earlier-wave interface check"
has "$E" '--ff-only'                   "AC-2.5: fast-forward integration"
has "$E" 'rebase'                      "AC-2.5: rebase onto feature branch"
has "$E" 'previously passing'          "AC-2.6: green-between-integrations rule"
has "$E" 'model: opus'                 "AC-2.8: escalation by dispatch-time override"
has skills/sdd-execute/SKILL.md 'Native' "AC-4.1: Native mode documented"
has "$E" 'progress\.md'                "AC-5.1: progress file"
has "$E" 'Rulings I made'              "AC-5.4: final rulings list"
has "$E" 'Task <N>: complete'          "AC-5.2: completion line format"

# I3 — Wave 0 is a schedulable task; I4 — implementer matches dispatch contract
has "$T" '^### Task T0: Contracts and stubs' "I3: template Wave 0 carries a Task T0 heading"
has "$E" 'Wave 0 is task T0'           "I3: execute runs Wave 0 as T0 first, sequentially"
has agents/implementer.md 'base SHA'   "I4: implementer takes a base SHA"
has agents/implementer.md 'reset --hard' "I4: implementer step 0 resets to base SHA"
has agents/implementer.md 'BLOCKED.*(commits|refus)|(commits|refus).*BLOCKED' "I4: implementer reports BLOCKED when reset refused or branch has commits"
has "$E" 'exact heading'               "I4: dispatch names plan path and exact heading"

# I5 — routing.md consistency; I6 — receiving-code-review; I7 — missing coverage-command
RT=skills/sdd-workflow/routing.md
lacks "$RT" 'completeness before planning.*sdd-review' "I5: no Mode A route to sdd-review"
has "$RT" 'spec-challenger'            "I5: pre-plan completeness routes to specify self-review / spec-challenger"
lacks "$RT" 'not dispatching to parallel agents' "I5: no contradiction with Parallel mode"
lacks "$RT" 'NOT invoked by `sdd-execute`' "I5: TDD ownership not contradicted"
has "$RT" 'Native mode'                "I5: TDD Native-mode exception"
RC=skills/receiving-code-review/reference.md
lacks "$RC" '[Rr]e-dispatch the reviewer' "I6: no reviewer re-dispatch (AC-6.10)"
lacks "$RC" 'Never skip the re-dispatch' "I6: re-dispatch rule removed"
has skills/sdd-review/reference.md 'coverage-command.*(missing|absent|undeclared)|(missing|absent|undeclared).*coverage-command' "I7: missing coverage-command handled separately"
lacks skills/sdd-review/reference.md 'or no coverage command exists' "I7: missing is not the unsupported path"

# I1 — bounded path reaches sdd-execute (Native mode, mini-spec ACs as tasks)
has "$E" 'mini-spec'                   "I1: execute handles bounded mini-spec without plan.md"
has "$E" '# SDD progress — spec: docs/specs/' "I1: execute creates progress with directory identity"
has skills/sdd-execute/SKILL.md 'mini-spec' "I1: execute SKILL names mini-spec path"
has skills/sdd-specify/SKILL.md 'bounded.*sdd-execute|sdd-execute.*bounded' "I1: specify handoff routes bounded to sdd-execute"

# Story 3 — models per role
assert_eq "$(fm_model agents/implementer.md)"    "sonnet" "AC-3.1: implementer on sonnet"
assert_eq "$(fm_model agents/code-reviewer.md)"  "opus"   "AC-3.1: code-reviewer on opus"
assert_eq "$(fm_model agents/spec-challenger.md)" "opus"  "AC-3.1: spec-challenger on opus"
assert_empty "$(fm_model skills/sdd-execute/SKILL.md)"    "AC-3.2: sdd-execute pins no model"
assert_eq "$(fm_model skills/sdd-brainstorm/SKILL.md)" "opus" "AC-3.3: sdd-brainstorm on opus"
assert_eq "$(fm_model skills/sdd-specify/SKILL.md)"    "opus" "AC-3.3: sdd-specify on opus"

# Story 6/7 — review and evidence
R=skills/sdd-review/SKILL.md
has "$R" 'review-package\.sh'          "AC-6.4: review uses review-package.sh"
has "$R" 'code-reviewer'               "AC-6.4: dispatches code-reviewer"
has skills/sdd-review/reference.md 'Declined to judge' "AC-6.5: declined-to-judge list"
has skills/sdd-review/reference.md 'reasonable user'   "AC-6.6: grade by reasonable user"
has skills/sdd-review/reference.md 'Fix: <finding-id> — .*RED→GREEN' "AC-6.7: fix pass proven by test"
has skills/sdd-review/reference.md 'Finding: <summary> — deferred' "AC-6.8: minors deferred"
lacks "$R" 'Mode A'                    "AC-12.3: Mode A removed from SKILL.md"
lacks skills/sdd-review/reference.md 'Mode A' "AC-12.3: Mode A removed from reference"
V=skills/sdd-review/evidence-template.md
present "$V"                           "AC-7.1: evidence template exists"
for s in 'Acceptance Criteria' 'Diff Branch Coverage' 'Uncovered Branches' 'Rulings' 'Deferred Minors'; do
  has "$V" "^## ${s}"                  "AC-7.1: evidence has ${s}"
done
has "$V" '^\*\*Status:\*\* FAIL'       "AC-7.5: evidence starts FAIL"
has skills/sdd-review/reference.md 'unsupported' "AC-7.6: unsupported fallback"

# Story 8 — coverage configuration
for k in coverage-command coverage-format branch-threshold; do
  has .claude/memory/steering/test-strategy.md "^${k}:|\*\*${k}:\*\*|^- \`${k}\`" "AC-8.1: steering declares ${k}"
  has skills/sdd-init/reference.md "${k}" "AC-8.3: sdd-init proposes ${k}"
done
has skills/sdd-init/reference.md 'missing coverage fields' "AC-8.4: sdd-init reports missing fields"

# Story 9 — merge gate wiring
has hooks/hooks.json 'pre-bash-merge-evidence-gate\.sh' "FR-9: hook registered"
assert_eq "$(jq -r '[.hooks.PreToolUse[] | select(.matcher=="Bash") | .hooks[].command] | map(select(test("merge-evidence"))) | length' "${ROOT}/hooks/hooks.json" 2>/dev/null)" "1" "FR-9: hook on Bash matcher"
has skills/finishing-a-development-branch/SKILL.md 'evidence\.md' "AC-9.1: finishing checks evidence"

# Story 10/11 — front-end
W=skills/sdd-workflow/SKILL.md
for p in spike bounded architectural; do has "$W" "$p" "AC-10.1: workflow names ${p} path"; done
has "$W" 'heavier'                     "AC-10.2: ambiguity takes heavier path"
has skills/sdd-specify/reference.md 'mini-spec' "AC-10.5: bounded mini-spec"
has skills/sdd-specify/reference.md 'spec-challenger' "AC-11.4: specify dispatches spec-challenger"
has skills/sdd-specify/reference.md 'Explore' "AC-11.1: exploration before first question"
has skills/sdd-specify/template.md '^## Design and Contracts' "AC-11.7: contracts live in spec"

# Story 12 — cuts and release
for s in sdd-tasks dispatching-parallel-agents requesting-code-review; do
  absent "skills/${s}"                 "AC-12.1: ${s} removed"
done
absent skills/sdd-plan/data-model-template.md     "AC-12.2: data-model template removed"
absent skills/sdd-plan/contracts-api-template.md  "AC-12.2: contracts template removed"
stale=$(cd "${ROOT}" && grep -rlE 'tasks\.md|NO TASKS without|sdd-tasks|dispatching-parallel-agents|requesting-code-review|data-model-template|contracts-api-template' skills agents hooks scripts README.md CLAUDE.md .claude/CLAUDE.md 2>/dev/null | tr '\n' ' ')
assert_empty "${stale}"                "AC-12.4: no stale references"
assert_eq "$(jq -r .version "${ROOT}/.claude-plugin/plugin.json" 2>/dev/null)" "5.0.0" "AC-12.5: plugin.json 5.0.0"
assert_eq "$(jq -r '.plugins[0].version // .version' "${ROOT}/.claude-plugin/marketplace.json" 2>/dev/null)" "5.0.0" "AC-12.5: marketplace.json 5.0.0"
for m in feedback_sdd_execute_subagent_dispatch feedback_superpowers_consolidation_pattern feedback_sdd_execute_worktree_branch_rename feedback_exit_worktree_not_proactive; do
  has ".claude/memory/${m}.md" '030' "AC-12.6: ${m} notes feature 030"
done

summarize
