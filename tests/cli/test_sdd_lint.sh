#!/usr/bin/env bash
# tests/cli/test_sdd_lint.sh — `sdd lint skills|plan|memory` (spec 032 T5). `lint progress` is in test_sdd_progress.sh.
set -uo pipefail  # intentionally omits -e: assertions run commands that fail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

echo "--- test_sdd_lint.sh ---"

# --- lint skills: one defect per fixture dir. Each prints exactly one "<file>: <rule>" line, exit 1.
# Fixture dirs hold a defective skill `alpha` (and a clean `beta`); `sdd-superpowers:<name>` resolves
# against the skills in the linted dir. The rule text must match the case-insensitive pattern given here.
#   <fixture dir>    <file the line names>              <rule pattern>
DEFECTS=(
  "over-limit      alpha/SKILL.md                     words|limit|250"
  "no-gates        alpha/SKILL.md                     Gates"
  "bad-description alpha/SKILL.md                     description|Use when"
  "broken-link     alpha/SKILL.md                     link|missing"
  "unknown-skill   alpha/SKILL.md                     skill|ghost"
  "ref-over-limit  alpha/references/detail.md         words|limit|800"
  "no-name         alpha/SKILL.md                     name"
  "long-description alpha/SKILL.md                    1024|description"
  "two-h1          alpha/SKILL.md                     H1"
  "no-steps        alpha/SKILL.md                     Steps"
)
for row in "${DEFECTS[@]}"; do
  read -r dir file pattern <<< "${row}"
  run_sdd lint skills "${FIX}/skills/${dir}"
  assert_eq "${CODE}" "1" "lint skills on defect fixture exits 1: ${dir}"
  assert_eq "$(printf '%s\n' "${OUT}" | grep -c .)" "1" "lint skills on defect fixture prints one line: ${dir}"
  line=$(printf '%s\n' "${OUT}" | grep -m1 .)
  assert_eq "$([[ "${line}" == *"${file}: "* ]] && echo named || echo "${line}")" "named" "lint skills names the file: ${dir}"
  assert_eq "$(printf '%s\n' "${line#*"${file}: "}" | grep -ciE "${pattern}" | tr -d ' ')" "1" "lint skills names the violated rule: ${dir}"
done

run_sdd lint skills "${FIX}/skills/clean"
assert_eq "${CODE}" "0" "clean fixture skill exits 0"
assert_eq "${OUT}" "" "clean fixture skill prints nothing"
new_tmp
run_sdd lint skills "${TMP}/no-such-dir"
assert_eq "$([[ "${CODE}" -ne 0 ]] && echo failed || echo passed)" "failed" "lint skills on a missing dir fails"

# --- lint plan
run_sdd lint plan "${ROOT}/docs/specs/031-per-spec-progress-handoff/plan.md"
assert_eq "${CODE}" "0" "lint plan: 031 plan.md clean"
run_sdd lint plan "${FIX}/plan_ok.md"
assert_eq "${CODE}" "0" "lint plan: fixture plan with every task field clean"
run_sdd lint plan "${HOOK_FIX}/plan_template_fence_outside_wave0.md"
assert_eq "${CODE}" "1" "lint plan: fence outside Wave 0 → 1"
assert_has "${OUT}" "plan_template_fence_outside_wave0.md: " "lint plan: fence outside Wave 0 names the file"
assert_eq "$(printf '%s\n' "${OUT}" | grep -ci 'fence')" "1" "lint plan: fence outside Wave 0 names the rule"
run_sdd lint plan "${FIX}/plan_missing_test_cases.md"
assert_eq "${CODE}" "1" "lint plan: missing Test cases → 1"
assert_has "${OUT}" "Test cases" "lint plan: missing Test cases names the field"
run_sdd lint plan "${FIX}/plan_six_review_focus.md"
assert_eq "${CODE}" "1" "lint plan: 6 Review Focus → 1"
assert_has "${OUT}" "Review Focus" "lint plan: 6 Review Focus names the section"
run_sdd lint plan "${TMP}/no-such-plan.md"
assert_eq "$([[ "${CODE}" -ne 0 ]] && echo failed || echo passed)" "failed" "lint plan: missing file fails"
run_sdd lint plan;                      assert_eq "${CODE}" "2" "usage error exits 2: lint plan without a file"
run_sdd lint nonsense x;                assert_eq "${CODE}" "2" "usage error exits 2: unknown lint target"
run_sdd lint;                           assert_eq "${CODE}" "2" "usage error exits 2: lint without a target"

# --- lint memory: same issue strings as the hook for each memory case
HOOK="${ROOT}/scripts/hooks/post-write-memory-validate.sh"
new_tmp; MEM="${TMP}"
mkdir -p "${MEM}/docs/specs" "${MEM}/.claude/memory"
echo "# Memory Index" > "${MEM}/.claude/memory/MEMORY.md"
echo "# No frontmatter"                                                   > "${MEM}/.claude/memory/no-frontmatter.md"
printf -- '---\nname: partial-test\n---\n# Body\n'                          > "${MEM}/.claude/memory/partial.md"
printf -- '---\ndescription: d\nmetadata:\n  type: feedback\n---\n# Body\n'   > "${MEM}/.claude/memory/noname.md"
printf -- '---\nname: unindexed\ndescription: d\nmetadata:\n  type: feedback\n---\n# Body\n' > "${MEM}/.claude/memory/unindexed.md"
printf -- '---\nname: valid-memory\ndescription: d\nmetadata:\n  type: feedback\n---\n# Body\n' > "${MEM}/.claude/memory/valid.md"
echo "- [valid-memory](valid.md) — test" >> "${MEM}/.claude/memory/MEMORY.md"

# hook_issues <file>: the issue lines ("- …") the hook emits for the file.
hook_issues() {
  jq -n --arg cwd "${MEM}" --arg path "$1" \
    '{"hook_event_name":"PostToolUse","session_id":"t1","cwd":$cwd,"tool_name":"Write","tool_input":{"file_path":$path}}' \
    | CLAUDE_PLUGIN_ROOT="${ROOT}" bash "${HOOK}" | jq -r '.hookSpecificOutput.additionalContext // empty' | grep '^- ' || true
}
for name in no-frontmatter partial noname unindexed valid; do
  file="${MEM}/.claude/memory/${name}.md"
  EXPECTED=$(hook_issues "${file}")
  SDD_CWD="${MEM}" run_sdd lint memory "${file}"
  if [[ -z "${EXPECTED}" ]]; then
    assert_eq "${CODE}" "0" "lint memory: same issues as hook, valid file exits 0: ${name}"
    assert_eq "${OUT}" "" "lint memory: same issues as hook, valid file prints nothing: ${name}"
  else
    assert_eq "${CODE}" "1" "lint memory: same issues as hook, exits 1: ${name}"
    MISSING=0
    while IFS= read -r issue; do
      issue="${issue#- }"
      printf '%s\n' "${OUT}" | grep -qF -- "${issue}" || { MISSING=$((MISSING + 1)); echo "    lint memory lacks hook issue: ${issue}"; }
    done <<< "${EXPECTED}"
    assert_eq "${MISSING}" "0" "lint memory: same issues as hook for each memory fixture: ${name}"
  fi
done
run_sdd lint memory "${MEM}/.claude/memory/noname.md"
assert_has "${OUT}" "missing the 'name' field" "lint memory: a file missing name: reports it"
run_sdd lint memory "${MEM}/.claude/memory/nonexistent.md"
assert_eq "$([[ "${CODE}" -ne 0 ]] && echo failed || echo passed)" "failed" "lint memory: missing file fails"

# --- lint memory: an index entry links the filename (underscores) while name: uses dashes, as in this repo's MEMORY.md
printf -- '---\nname: reference-linked-by-file\ndescription: d\nmetadata:\n  type: reference\n---\n# Body\n' > "${MEM}/.claude/memory/reference_linked_by_file.md"
echo "- [Linked by file](reference_linked_by_file.md) — test" >> "${MEM}/.claude/memory/MEMORY.md"
SDD_CWD="${MEM}" run_sdd lint memory "${MEM}/.claude/memory/reference_linked_by_file.md"
assert_eq "${CODE}:${OUT}" "0:" "lint memory: indexed by its linked filename passes even when name: differs"
SDD_CWD="${MEM}" run_sdd lint memory "${MEM}/.claude/memory/unindexed.md"
assert_eq "${CODE}" "1" "lint memory: a file neither linked nor named in MEMORY.md still fails"

summarize
