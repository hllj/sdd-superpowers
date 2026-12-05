#!/usr/bin/env bash
# tests/test_structure.sh — structure and contract checks for the lean plugin (spec 032). No wording locks:
# every check is a file, frontmatter field, section, count or keyword named by an AC or by the plan.
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/hooks/helpers.sh"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
source "${ROOT}/scripts/lib/progress-grammar.sh"
source "${ROOT}/scripts/lib/lint.sh"

echo "--- test_structure.sh ---"

# ====================================================================================================
# RF5 keyword table: one distinctive keyword per Load-Bearing hard gate (spec 032 Load-Bearing Rules).
#   owner skill -> keyword that MUST appear (case-sensitive, fixed string) inside the owner's `## Gates`.
# Test "each owner's Gates names its hard-gate keyword" checks the owner's Gates contains it.
# Test "no Gates keyword restated outside its owner" checks NO OTHER skill's Gates contains it.
# So a non-owner skill refers to the owner by skill name and never repeats the keyword in its own Gates.
# Wave 2 skill authors: write the rule once in the owner's Gates using the keyword; if a keyword proves a
# poor fit, change it here (and only here) in the same commit as the skill.
# ====================================================================================================
# gate_keyword <skill>: a case table, because macOS bash 3.2 has no associative arrays.
gate_keyword() {
  case "$1" in
    sdd-brainstorm) echo 'ADR' ;; # no specify until prd.md and every linked ADR are approved
    sdd-specify) echo 'Status: Approved' ;; # set only after the user approves; others say "approved spec"
    sdd-plan) echo 'NEEDS CLARIFICATION' ;; # no plan with an unapproved spec or open clarifications
    sdd-execute) echo 'main/master' ;; # never execute on main/master; Parallel mode never in-session
    sdd-review) echo 'one fix pass' ;; # one review, one fix pass, RED then GREEN
    finishing-a-development-branch) echo 'evidence-check' ;; # evidence gate before merge or PR
    session-wrap) echo 'lesson' ;; # no memory or lesson write without approval
    test-driven-development) echo 'failing test' ;; # Iron Law: no code without a failing test
    verification-before-completion) echo 'fresh evidence' ;; # no completion claim without fresh evidence
  esac
}
GATE_OWNERS=(sdd-brainstorm sdd-specify sdd-plan sdd-execute sdd-review finishing-a-development-branch session-wrap test-driven-development verification-before-completion)

SKILLS13=(sdd-workflow sdd-init sdd-integrations sdd-brainstorm sdd-specify sdd-plan sdd-execute sdd-review
  finishing-a-development-branch session-wrap test-driven-development systematic-debugging verification-before-completion)
# Skills that append progress lines; each keeps its templates in a `### Progress lines` subsection (plan Global Constraints).
WRITER_SKILLS=(sdd-workflow sdd-brainstorm sdd-specify sdd-plan sdd-execute sdd-review finishing-a-development-branch session-wrap)
REMOVED_SKILLS=(subagent-driven-development receiving-code-review sdd-spec-update using-git writing-skills)

# --- helpers
skill_md() { printf '%s/skills/%s/SKILL.md' "${ROOT}" "$1"; }
# section <file> <exact heading line>: lines after the heading up to the next heading of the same or higher level.
section() {
  awk -v h="$2" 'BEGIN{match(h,/^#+/); lvl=RLENGTH} $0==h{f=1;next} f&&/^#+ /{match($0,/^#+/); if(RLENGTH<=lvl) exit} f' "$1" 2>/dev/null
}
gates_of() { section "$(skill_md "$1")" '## Gates'; }
# fm_get <file> <key>: value of a single-line frontmatter key (empty if absent).
fm_get() { awk -v k="$2" 'NR==1&&$0=="---"{f=1;next} f&&$0=="---"{exit} f&&index($0,k": ")==1{sub(k": ",""); print; exit}' "$1" 2>/dev/null; }
# md_files <dir…>: every .md file under the dirs, NUL-free, sorted.
md_files() { find "$@" -type f -name '*.md' 2>/dev/null | sort; }
SHIPPED_MD=$(md_files "${ROOT}/skills" "${ROOT}/agents"; [[ -f "${ROOT}/README.md" ]] && echo "${ROOT}/README.md")

# ===== Skill set (AC-1.1, AC-1.5, AC-1.6) =====
ACTUAL=$(find "${ROOT}/skills" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; 2>/dev/null | sort | tr '\n' ' ')
EXPECTED=$(printf '%s\n' "${SKILLS13[@]}" | sort | tr '\n' ' ')
assert_eq "${ACTUAL}" "${EXPECTED}" "exactly 13 skill dirs"
MISSING_MD=""; for s in "${SKILLS13[@]}"; do [[ -f "$(skill_md "${s}")" ]] || MISSING_MD+="${s} "; done
assert_eq "${MISSING_MD}" "" "every skill dir holds a SKILL.md"

for name in "${REMOVED_SKILLS[@]}"; do
  HITS=$(cd "${ROOT}" && grep -rIl --exclude-dir=.git -- "${name}" skills agents scripts hooks bin README.md docs/contributing.md 2>/dev/null | tr '\n' ' ')
  assert_eq "${HITS}" "" "removed skill names absent: ${name}"
done

assert_eq "$([[ -f "${ROOT}/.claude/skills/writing-skills/SKILL.md" && ! -e "${ROOT}/skills/writing-skills" ]] && echo local-only || echo "not local-only")" \
  "local-only" "writing-skills is repo-local only"

# ===== Word counts (AC-1.3); per-file limits are enforced by `sdd lint skills` =====
TOTAL_WORDS=0
for s in "${SKILLS13[@]}"; do
  w=$(body_words "$(skill_md "${s}")" 2>/dev/null); w="${w:-0}"
  [[ "${w}" =~ ^[0-9]+$ ]] || w=0
  TOTAL_WORDS=$((TOTAL_WORDS + w))
done
echo "  total SKILL.md body words: ${TOTAL_WORDS}"
assert_eq "$([[ "${TOTAL_WORDS}" -gt 0 && "${TOTAL_WORDS}" -le 4000 ]] && echo within || echo "${TOTAL_WORDS}")" "within" "total SKILL.md words are 1..4000"

# ===== Discipline skills (AC-2.1) =====
for s in test-driven-development systematic-debugging verification-before-completion; do
  F=$(skill_md "${s}")
  OK=yes
  grep -qi 'Iron Law' "${F}" 2>/dev/null || OK="no Iron Law"
  grep -qE '^[0-9]+\. ' "${F}" 2>/dev/null || OK="no numbered steps"
  grep -qi 'Red flags' "${F}" 2>/dev/null || OK="no Red flags"
  assert_eq "${OK}" "yes" "discipline skills have Iron Law, numbered steps, Red flags: ${s}"
done

# ===== Removed support files (AC-2.2, AC-2.3) =====
LEFT=$(find "${ROOT}/skills/systematic-debugging" \( -name 'test-pressure-*.md' -o -name 'test-academic.md' \) 2>/dev/null | tr '\n' ' ')
assert_eq "${LEFT}" "" "test-pressure and visual companion files absent: debugging part"
LEFT=$(find "${ROOT}/skills/sdd-brainstorm" \( -name scripts -o -name visual-companion.md -o -name server.cjs -o -name helper.js -o -name frame-template.html \) 2>/dev/null | tr '\n' ' ')
assert_eq "${LEFT}" "" "test-pressure and visual companion files absent: brainstorm part"

MISSING=""
for f in find-polluter.sh condition-based-waiting-example.ts; do
  P=$(find "${ROOT}/skills/systematic-debugging" -type f -name "${f}" 2>/dev/null | head -n 1)
  if [[ -z "${P}" ]]; then MISSING+="${f}(absent) "; continue; fi
  grep -rqF -- "${f}" "${ROOT}/skills/systematic-debugging" --include='*.md' 2>/dev/null || MISSING+="${f}(unlinked) "
done
assert_eq "${MISSING}" "" "find-polluter.sh and condition-based-waiting-example.ts present and linked"

VM="${ROOT}/skills/sdd-brainstorm/references/visual-mockups.md"
assert_eq "$([[ -f "${VM}" ]] && grep -qi 'mockup' "${VM}" && grep -qi 'inline' "${VM}" && echo ok || echo bad)" "ok" "visual-mockups reference exists"

# ===== sdd-init and workflow (AC-2.4, AC-3.5) =====
TPL="${ROOT}/skills/sdd-init/templates"
MISSING=""
for f in foundation.md tech-stack.md test-strategy.md conventions.md team-practices.md integrations.md MEMORY.md claude-md.md git-convention.md; do
  [[ -f "${TPL}/${f}" ]] || MISSING+="${f} "
done
SETTINGS_WRITES=$(grep -rIniE 'settings\.json' "${ROOT}/skills/sdd-init" 2>/dev/null | grep -viE 'never|not |no ' | tr '\n' ' ')
assert_eq "${MISSING}${SETTINGS_WRITES}" "" "sdd-init templates present, no settings.json"

WF=$(skill_md sdd-workflow)
OK=yes
grep -qF '!`sdd status`' "${WF}" 2>/dev/null || OK="no inline injection"
[[ "$(fm_get "${WF}" allowed-tools)" == "Bash(sdd status)" ]] || OK="allowed-tools is '$(fm_get "${WF}" allowed-tools)'"
OTHERS=""; for s in "${SKILLS13[@]}"; do [[ "${s}" == sdd-workflow ]] || { [[ -n "$(fm_get "$(skill_md "${s}")" allowed-tools)" ]] && OTHERS+="${s} "; }; done
assert_eq "${OK}${OTHERS:+ also on: ${OTHERS}}" "yes" "workflow injects status with allowed-tools"

TS="${TPL}/test-strategy.md"
OK=yes; for k in coverage-command coverage-format branch-threshold; do grep -qF -- "${k}" "${TS}" 2>/dev/null || OK="missing ${k}"; done
assert_eq "${OK}" "yes" "test-strategy steering template has coverage keys"

# ===== Brainstorm, specify, plan, execute (AC-4.5, AC-6.4, AC-9.4, AC-11.4) =====
for s in sdd-brainstorm sdd-specify; do
  assert_eq "$(section "$(skill_md "${s}")" '## Steps' | grep -cF 'sdd new')" "1" "brainstorm and specify call sdd new: ${s} Steps"
done

DISPATCH="${ROOT}/skills/sdd-execute/references/dispatch.md"
OK=yes
for k in 'Read first:' 'Prior decisions:' 'Write your full report to:' 'Reply in'; do grep -qF -- "${k}" "${DISPATCH}" 2>/dev/null || OK="dispatch.md lacks '${k}'"; done
ELSEWHERE=$(grep -rlF -e 'Write your full report to:' -e 'Prior decisions:' "${ROOT}/skills" "${ROOT}/agents" 2>/dev/null | grep -vF "${DISPATCH}" | tr '\n' ' ')
assert_eq "${OK}${ELSEWHERE:+ restated in: ${ELSEWHERE}}" "yes" "dispatch shape only in sdd-execute/references/dispatch.md"

PLAN_TEXT=$(cat "$(skill_md sdd-plan)" "${ROOT}"/skills/sdd-plan/references/*.md 2>/dev/null)
OK=yes
printf '%s\n' "${PLAN_TEXT}" | grep -qE '10 lines|≤ ?10' || OK="no 10-line summary"
printf '%s\n' "${PLAN_TEXT}" | grep -qE 'Ruling:' || OK="mode not recorded as a Ruling"
printf '%s\n' "${PLAN_TEXT}" | grep -qiE 'wait(ing)? for (the user'"'"'?s? )?(plan )?approval|ask the user to approve|until the user approves the plan' && OK="waits for approval"
assert_eq "${OK}" "yes" "plan skill has no approval wait and posts a ≤10-line summary"

REVIEWERS=$(find "${ROOT}/skills/sdd-brainstorm" -type f -iname '*review*' 2>/dev/null)
OK=yes; [[ -n "${REVIEWERS}" ]] || OK="no reviewer template found"
while IFS= read -r f; do [[ -z "${f}" ]] || grep -qF 'model: sonnet' "${f}" || OK="${f##*/} lacks model: sonnet"; done <<< "${REVIEWERS}"
assert_eq "${OK}" "yes" "PRD reviewer template names model: sonnet"

# ===== Cross-skill rules (AC-1.7, AC-5.6, AC-8.2, AC-11.1) =====
LOOKUP=$(grep -rln 'loaded-by' "${ROOT}/skills" --include='*.md' 2>/dev/null | grep -v '/templates/' | tr '\n' ' ')
assert_eq "${LOOKUP}" "" "steering lookup procedure absent from skills"

# Progress lines: backticked templates in each writer's `### Progress lines` subsection, validated in template mode.
progress_templates() { # <skill>: one template line per output line
  local f body span
  for f in "${ROOT}/skills/$1/SKILL.md" "${ROOT}/skills/$1"/references/*.md; do
    [[ -f "${f}" ]] || continue
    section "${f}" '### Progress lines' | grep -o '`[^`]*`' | sed 's/^`//; s/`$//' | while IFS= read -r span; do
      if [[ "${span}" == "sdd progress add"* ]]; then
        # the 3-arg form is required: `sdd progress add <spec-dir> "<line>"`
        [[ "${span}" == 'sdd progress add <spec-dir> "'* ]] || { printf 'BAD-PREFIX: %s\n' "${span}"; continue; }
        span=$(printf '%s' "${span}" | sed -n 's/.*"\(.*\)"[^"]*$/\1/p')
      fi
      [[ "${span}" =~ ^(Phase:|Task\ |Wave\ |Ruling:|BLOCKED:|Fix:|Finding:|Handoff:) ]] && printf '%s\n' "${span}"
    done
  done
}
for s in "${WRITER_SKILLS[@]}"; do
  T=$(progress_templates "${s}")
  if [[ -z "${T}" ]]; then assert_eq "no templates" "at least one valid template" "every Progress lines template valid: ${s}"; continue; fi
  BAD=0
  while IFS= read -r tpl; do
    progress_check_line --template "${tpl}" >/dev/null || { BAD=$((BAD + 1)); echo "    invalid template in ${s}: ${tpl}"; }
  done <<< "${T}"
  assert_eq "${BAD}" "0" "every Progress lines template valid: ${s}"
done

# Finishing: the integration choice is asked first; the finish line and evidence check follow, for merge or PR only.
FIN_STEPS=$(section "$(skill_md finishing-a-development-branch)" '## Steps')
step_no() { printf '%s\n' "${FIN_STEPS}" | grep -nF -- "$1" | head -n 1 | cut -d: -f1; }
N_ASK=$(step_no 'Ask one chat question'); N_LINE=$(step_no 'Phase: finish'); N_EVID=$(step_no 'evidence-check')
assert_eq "$([[ -n "${N_ASK}" && -n "${N_LINE}" && -n "${N_EVID}" && "${N_ASK}" -lt "${N_LINE}" && "${N_LINE}" -lt "${N_EVID}" ]] && echo ordered || echo "ask=${N_ASK:-none} line=${N_LINE:-none} evidence=${N_EVID:-none}")" \
  "ordered" "finishing: choice step precedes the finish-line step, which precedes evidence-check"
assert_eq "$(printf '%s\n' "${FIN_STEPS}" | grep -F 'Phase: finish' | grep -qiE 'merge|option 1' && echo scoped || echo unscoped)" \
  "scoped" "finishing: finish line is written for merge or PR only"
assert_eq "$(grep -ciE 'before option|before the (choice|question)' "${ROOT}/skills/finishing-a-development-branch/references/options.md")" "0" \
  "finishing: options.md does not order the finish line before the choice"

# Review: evidence.md is committed with the review progress lines so finishing's --ref HEAD sees it.
assert_eq "$(section "$(skill_md sdd-review)" '## Steps' | grep -F 'evidence.md' | grep -qi 'commit' && echo commits || echo "no commit of evidence.md")" \
  "commits" "sdd-review steps commit evidence.md"

# No removed shared-lib path left in rules, docs or shipped skills.
STALE=$(cd "${ROOT}" && grep -rIl -- 'scripts/hooks/lib' .claude/rules CLAUDE.md docs/contributing.md skills agents 2>/dev/null | tr '\n' ' ')
assert_eq "${STALE}" "" "no scripts/hooks/lib reference in rules, CLAUDE.md, contributing, skills, agents"

# RF5: each hard gate is stated once, in its owner's `## Gates`.
for s in "${GATE_OWNERS[@]}"; do
  G=$(gates_of "${s}"); K="$(gate_keyword "${s}")"
  assert_eq "$([[ -n "${G}" ]] && printf '%s\n' "${G}" | grep -qF -- "${K}" && echo named || echo "Gates ${G:+present but }lacks '${K}'")" \
    "named" "each owner's Gates names its hard-gate keyword: ${s}"
done
RESTATED=""
for owner in "${GATE_OWNERS[@]}"; do
  [[ -n "$(gates_of "${owner}")" ]] || RESTATED+="${owner}(no Gates) "      # keeps this check from passing vacuously
  K="$(gate_keyword "${owner}")"
  for s in "${SKILLS13[@]}"; do
    [[ "${s}" == "${owner}" ]] && continue
    gates_of "${s}" | grep -qF -- "${K}" && RESTATED+="${s}:'${K}' "
  done
done
assert_eq "${RESTATED}" "" "no Gates keyword restated outside its owner"

# SHIPPED_MD is deliberately unquoted: it is a newline-separated list of paths without spaces (word splitting intended).
# shellcheck disable=SC2086
VIOLATIONS=$(grep -nE '(ask|tell) the user to run|(you|user) (should |must )?run .*\bsdd ' ${SHIPPED_MD} 2>/dev/null | tr '\n' ' ')
assert_eq "${VIOLATIONS}" "" "no skill tells the user to run sdd"
# Not vacuous: the workflow skill does call sdd itself, as an agent step.
assert_eq "$(grep -cE 'sdd (status|new|progress add)' "$(skill_md sdd-workflow)" 2>/dev/null | awk '{print ($1>0)?"calls sdd":"no sdd call"}')" \
  "calls sdd" "no skill tells the user to run sdd: sdd-workflow calls sdd as an agent step"

# ===== Pins (AC-6.5, AC-7.6, AC-9.1, AC-10.6) =====
A="${ROOT}/agents"
OK=yes
[[ "$(fm_get "${A}/implementer.md" model)" == sonnet ]] || OK="implementer model"
[[ "$(fm_get "${A}/implementer.md" disallowedTools)" == Agent ]] || OK="implementer disallowedTools"
[[ "$(fm_get "${A}/spec-challenger.md" model)" == opus ]] || OK="spec-challenger model"
[[ "$(fm_get "${A}/spec-challenger.md" tools)" == "Read, Grep, Glob" ]] || OK="spec-challenger tools"
[[ "$(fm_get "${A}/code-reviewer.md" model)" == opus ]] || OK="code-reviewer model"
[[ "$(fm_get "${A}/code-reviewer.md" tools)" == "Read, Grep, Glob, Bash" ]] || OK="code-reviewer tools"
[[ "$(fm_get "${A}/code-reviewer.md" description)" == "Use when "* ]] || OK="code-reviewer one-line description starting 'Use when'"
assert_eq "${OK}" "yes" "agent frontmatter pins"

IMPL="${A}/implementer.md"
OK=yes
grep -qi 'brief' "${IMPL}" 2>/dev/null || OK="no brief"
grep -qi 'report' "${IMPL}" 2>/dev/null || OK="no report path"
grep -qE '15 lines' "${IMPL}" 2>/dev/null || OK="no 15-line reply limit"
assert_eq "${OK}" "yes" "implementer reply contract ≤15 lines"

# Worktree-isolated agents can write only inside their worktree, so the report path is relative to it (coverage run C6).
OK=yes
grep -qF 'relative to your working root' "${IMPL}" 2>/dev/null || OK="implementer: report path not relative to its working root"
grep -qiF 'never commit the report' "${IMPL}" 2>/dev/null || OK="implementer: may commit the report"
PAR="${ROOT}/skills/sdd-execute/references/parallel.md"
grep -qF '<worktree>/<report path>' "${PAR}" 2>/dev/null || OK="parallel.md: controller does not read the report from the worktree"
grep -qiE 'never `?--force`?' "${PAR}" 2>/dev/null || OK="parallel.md: worktree removal may be forced"
assert_eq "${OK}" "yes" "implementer report stays in its own worktree; removal never forced"

# Unsupported coverage still has to meet branch-threshold; Rulings never stand in for coverage (coverage run C6).
REVIEW_REF="${ROOT}/skills/sdd-review/references/review.md"
OK=yes
grep -F 'unsupported' "${REVIEW_REF}" 2>/dev/null | grep -qF 'branch-threshold' || OK="review.md: unsupported case does not apply branch-threshold"
grep -qF 'all enumerated branches resolved' "${REVIEW_REF}" 2>/dev/null && OK="review.md: Rulings can still resolve enumerated branches toward PASS"
assert_eq "${OK}" "yes" "unsupported coverage still meets branch-threshold"

# Pins as in v5.0.0: "<model>|<effort>" ("-" when unpinned).
# pin_of <skill>: a case table, because macOS bash 3.2 has no associative arrays.
pin_of() {
  case "$1" in
    sdd-workflow) echo '-|-' ;;
    sdd-init) echo '-|-' ;;
    sdd-integrations) echo '-|-' ;;
    sdd-brainstorm) echo 'opus|high' ;;
    sdd-specify) echo 'opus|-' ;;
    sdd-plan) echo 'opus|high' ;;
    sdd-execute) echo '-|high' ;;
    sdd-review) echo '-|-' ;;
    finishing-a-development-branch) echo 'sonnet|high' ;;
    session-wrap) echo '-|-' ;;
    test-driven-development) echo 'sonnet|high' ;;
    systematic-debugging) echo 'sonnet|high' ;;
    verification-before-completion) echo '-|-' ;;
  esac
}
BAD=""
for s in "${SKILLS13[@]}"; do
  M=$(fm_get "$(skill_md "${s}")" model); E=$(fm_get "$(skill_md "${s}")" effort)
  [[ "${M:--}|${E:--}" == "$(pin_of "${s}")" ]] || BAD+="${s}(${M:--}|${E:--}) "
done
assert_eq "${BAD}" "" "skill model pins unchanged"

# ===== Hooks and scripts (AC-7.2, AC-9.2, AC-10.1, AC-10.3) =====
HOOK_TRIPLES=$(jq -r '.hooks | to_entries[] | .key as $e | .value[] | (.matcher // "") as $m | .hooks[] | "\($e)@@\($m)@@\(.command | sub("\"$"; "") | sub("^.*/"; ""))"' "${ROOT}/hooks/hooks.json" 2>/dev/null | sort | tr '\n' ' ')
EXPECTED_TRIPLES=$(printf '%s\n' \
  'SessionStart@@@@session-start.sh' \
  'PreToolUse@@Write@@pre-write-plan-gate.sh' 'PreToolUse@@Write@@pre-write-edit-state.sh' \
  'PreToolUse@@Bash@@pre-bash-merge-evidence-gate.sh' 'PreToolUse@@Edit@@pre-write-edit-state.sh' \
  'PostToolUse@@Write@@post-write-memory-validate.sh' 'PostToolUse@@Skill@@post-skill-integration-check.sh' \
  'SubagentStart@@^(sdd-superpowers:)?(implementer|spec-challenger|code-reviewer)$@@subagent-start.sh' \
  'PreToolUse@@Edit@@pre-write-plan-gate.sh' 'Stop@@@@stop.sh' | sort | tr '\n' ' ')
assert_eq "${HOOK_TRIPLES}" "${EXPECTED_TRIPLES}" "hooks.json: same 8 scripts, anchored SubagentStart matcher"

LEFTOVER=""
[[ -e "${ROOT}/scripts/hooks/lib" ]] && LEFTOVER+="scripts/hooks/lib "
[[ -e "${ROOT}/scripts/review-package.sh" ]] && LEFTOVER+="scripts/review-package.sh "
assert_eq "${LEFTOVER}" "" "scripts/hooks/lib and scripts/review-package.sh absent"
MISSING=""
for l in detect-active-spec progress progress-grammar status new brief steering evidence lint shell-words review-package-lib; do
  [[ -f "${ROOT}/scripts/lib/${l}.sh" ]] || MISSING+="${l}.sh "
done
assert_eq "${MISSING}" "" "scripts/lib holds the shared libraries"
assert_eq "$([[ -x "${ROOT}/bin/sdd" ]] && echo executable || echo not)" "executable" "bin/sdd is executable"

GONE=""
for f in tests/hooks/test_pipeline_contracts.sh tests/hooks/test_progress_contracts.sh tests/016-verify-skill-structure.sh tests/hooks/test_skill_structure_016.sh; do
  [[ -e "${ROOT}/${f}" ]] && GONE+="${f} "
done
assert_eq "${GONE}" "" "wording-locked tests absent"
MISSING=""
for t in status new progress brief review_package evidence steering lint; do [[ -f "${ROOT}/tests/cli/test_sdd_${t}.sh" ]] || MISSING+="${t} "; done
assert_eq "${MISSING}" "" "each of the 8 subcommands has a CLI test file"

# ===== Release and docs (AC-1.7-adjacent, AC-6.6, AC-7.7-adjacent, AC-10.7 to AC-10.9) =====
PV=$(jq -r .version "${ROOT}/.claude-plugin/plugin.json" 2>/dev/null)
MV=$(jq -r '.plugins[0].version // .version' "${ROOT}/.claude-plugin/marketplace.json" 2>/dev/null)
assert_eq "${PV} ${MV}" "6.0.2 6.0.2" "versions equal and 6.0.2"

CL=$(awk '/^## \[5\.0\.0\]/{f=1;next} f&&/^## \[/{exit} f' "${ROOT}/CHANGELOG.md" 2>/dev/null)
BRK=$(printf '%s\n' "${CL}" | awk '/^### BREAKING/{f=1;next} f&&/^### /{exit} f')
OK=yes
for k in subagent-driven-development receiving-code-review sdd-spec-update using-git writing-skills 'review-package' 'settings.json' 'visual companion'; do
  printf '%s\n' "${BRK}" | grep -qiF -- "${k}" || OK="BREAKING lacks '${k}'"
done
assert_eq "${OK}" "yes" "CHANGELOG 5.0.0 BREAKING items"

REQ=$(awk '/^## Requirements/{f=1;next} f&&/^## /{exit} f' "${ROOT}/README.md" 2>/dev/null)
CMDS=$(grep -nE 'sdd (status|new|progress|brief|review-package|evidence-check|steering|lint)' "${ROOT}/README.md" 2>/dev/null | tr '\n' ' ')
OK=yes
printf '%s\n' "${REQ}" | grep -qE 'Claude Code.*[0-9]+\.[0-9]+|[0-9]+\.[0-9]+.*Claude Code' || OK="Requirements lacks a Claude Code version"
assert_eq "${OK}${CMDS:+ README lists sdd commands: ${CMDS}}" "yes" "README Requirements has min version, no sdd command list in usage"

OK=yes
for k in 'sdd status' 'sdd new' 'sdd progress add' 'sdd brief' 'sdd review-package' 'sdd evidence-check' 'sdd steering' 'sdd lint'; do
  grep -qF -- "${k}" "${ROOT}/docs/contributing.md" 2>/dev/null || OK="contributing lacks '${k}'"
done
assert_eq "${OK}" "yes" "contributing documents the 8 subcommands"

assert_eq "$(grep -cxF '.sdd/' "${ROOT}/.gitignore" 2>/dev/null)" "1" ".gitignore has .sdd/"

EVT=$(find "${ROOT}/skills/sdd-review" -type f -iname '*evidence*.md' 2>/dev/null | head -n 1)
OK=yes; [[ -n "${EVT}" ]] || OK="no evidence template under skills/sdd-review"
if [[ -n "${EVT}" ]]; then
  grep -qxF '**Status:** FAIL' "${EVT}" || OK="template does not start at **Status:** FAIL"
  for h in '## Acceptance Criteria' '## Diff Branch Coverage' '## Uncovered Branches' '## Rulings' '## Deferred Minors' '## User Approval'; do
    grep -qxF -- "${h}" "${EVT}" || OK="template lacks '${h}'"
  done
  grep -q 'Final:' "${EVT}" && OK="template still uses Final: lines"
fi
assert_eq "${OK}" "yes" "evidence template sections and starts FAIL"

# Steering `loaded-by` names only skills that exist
BAD=""
for f in "${ROOT}"/.claude/memory/steering/*.md; do
  for s in $(sed -n 's/^loaded-by:[[:space:]]*//p' "$f" | tr ',' ' '); do
    [[ -f "${ROOT}/skills/${s}/SKILL.md" ]] || BAD="${BAD}${s} "
  done
done
assert_eq "${BAD}" "" "steering loaded-by lists only existing skills"
grep -qF '**SHA:**' "${ROOT}/skills/sdd-review/templates/evidence.md"
assert_eq "$?" "0" "evidence template has the SHA line"

# 033 Story 3: no skill step is left open
has_in() { grep -qF -- "$2" "${ROOT}/$1" && echo yes || echo no; }
assert_eq "$(has_in skills/sdd-execute/SKILL.md 'commit the spec directory by name')" "yes" "033 AC-3.1: execute commits the spec documents"
assert_eq "$(has_in skills/sdd-review/SKILL.md 'pass `-` as `<spec-dir>`')" "yes" "033 AC-3.3: review with no spec passes -"
assert_eq "$(has_in skills/sdd-review/SKILL.md 'write no `evidence.md`')" "yes" "033 AC-3.3: review with no spec writes no evidence"
assert_eq "$(has_in agents/implementer.md 'ask before starting')" "no" "033 AC-3.4: implementer is not told to ask"
assert_eq "$(has_in agents/implementer.md 'report NEEDS_CONTEXT')" "yes" "033 AC-3.4: implementer reports NEEDS_CONTEXT"
assert_eq "$(has_in skills/finishing-a-development-branch/SKILL.md 'send the user to')" "no" "033 AC-3.5: finishing does not hand the user a skill"
assert_eq "$(has_in skills/finishing-a-development-branch/SKILL.md 'invoke `sdd-superpowers:sdd-review`')" "yes" "033 AC-3.5: finishing invokes sdd-review"

# 033 review fixes M1 and M2
REVIEW_STEPS=$(section "$(skill_md sdd-review)" '## Steps')
assert_eq "$(grep '^2\.' <<< "${REVIEW_STEPS}" | grep -c 'stop')" "0" "033 M1: step 2 does not stop a no-spec review before the reviewer"
assert_eq "$(grep '^3\.' <<< "${REVIEW_STEPS}" | grep -c 'write no `evidence.md`')" "1" "033 M1: the stop comes after the dispatch"
assert_eq "$(has_in skills/finishing-a-development-branch/SKILL.md 'without dispatching a second reviewer')" "yes" "033 M2: a failed evidence check does not trigger a second review"

# ===== 034: docs match the behaviour =====
HOOKDOC=$(cat "${ROOT}/CLAUDE.md")
assert_eq "$(grep -c -F '`PreToolUse` on `Write` and `Edit` → `pre-write-plan-gate.sh`' <<< "${HOOKDOC}")" "1" "034 AC-1.1: CLAUDE.md plan gate covers Write and Edit"
assert_eq "$(grep -c -E '^- `Stop` .*reaches the agent.*once per session' <<< "${HOOKDOC}")" "1" "034 AC-1.1: CLAUDE.md Stop reminder reaches the agent once"
REL="${ROOT}/.claude/memory/feedback_release_process.md"
assert_eq "$(grep -c -F 'scripts/bump-version.sh X.Y.Z' "${REL}" | tr -d ' ')" "1" "034 AC-1.3: release memory names the bump script"
assert_eq "$(grep -c -F 'scripts/bump-version.sh --check' "${REL}" | tr -d ' ')" "1" "034 AC-1.3: release memory names --check"

summarize
