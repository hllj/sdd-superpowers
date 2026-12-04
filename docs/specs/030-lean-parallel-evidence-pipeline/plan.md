# Implementation Plan: Lean, Parallel, Evidence-Gated SDD Pipeline

**Spec:** docs/specs/030-lean-parallel-evidence-pipeline/spec.md
**Decisions:** docs/adr/030-contract-level-plans.md, docs/adr/030-parallel-wave-worktree-execution.md, docs/adr/030-evidence-and-diff-branch-coverage-gate.md, docs/adr/030-single-final-review-single-fix-pass.md
**Created:** 2026-12-04

> **Format ruling.** This plan is written in the contract-level format from ADR 030-contract-level-plans, which is Accepted. It does not follow the current `sdd-plan` template, which this feature replaces.
>
> **Why:** most units are skill prose. Writing that prose in full here would produce a 6–7k word plan, which is exactly the problem this feature fixes.
>
> **Cost if wrong:** implementers have less guidance on wording. This is mitigated by Wave 0 contract tests, which pin every structural AC.

## Context

The spec fixes four problems:
1. long plans;
2. sequential execution;
3. model cost;
4. unprovable "done".

This plan turns the 12 stories into ten tasks across five waves. The waves follow the PRD's phase order, so the repo's own pipeline stays usable while it is rebuilt.

This plan is executed by the *current* `sdd-execute`. The controller rules on green-between-integrations (AC-2.6) for Wave 0 tests whose owning task has not been integrated yet.

## Global Constraints

- Every SKILL.md follows `.claude/rules/skill-writing.md`:
  - frontmatter under 1024 chars, `description` starts "Use when…";
  - one `#` heading;
  - ≤500 words, except reference files;
  - passes `bash tests/016-verify-skill-structure.sh`, which checks `<examples>`, `## Constraints`, `## Error Handling` with "User requests gate bypass", and ≤500 lines.
- Every Bash script follows `.claude/rules/bash-scripting.md`:
  - `#!/usr/bin/env bash` and `set -euo pipefail`;
  - quoted `"${var}"`, `[[ ]]` conditionals, `local` variables;
  - no `eval`, no parsing `ls` output.
- Hooks follow `.claude/rules/hook-scripts.md`:
  - `INPUT=$(cat)` at the top;
  - `detect_sdd_project "$CWD" || exit 0` first;
  - the canonical jq deny template;
  - shared logic in `scripts/hooks/lib/`;
  - finishes in under 5s;
  - no side effects on deny.
- Tests follow `.claude/rules/test-scripts.md`:
  - source `helpers.sh` first;
  - every assertion carries a label;
  - temp dirs removed;
  - end with `summarize`;
  - include negative paths.
- `hooks/hooks.json`, `plugin.json`, and `marketplace.json` pass `jq .`. Hook commands use `${CLAUDE_PLUGIN_ROOT}` and declare `timeout` (5 for gates).
- The merge-gate hook never executes content read from `evidence.md` or from branch names. It matches with a fixed pattern only and uses no `eval`.
- `review-package.sh` runs in under 10s for a diff of ≤5,000 changed lines.
- Each wave leaves the pipeline usable. No skill may reference a skill that does not exist yet or that was already removed.
- **Suite command:** `bash tests/hooks/run_all.sh && bash tests/016-verify-skill-structure.sh`

## Review Focus

1. **Spaces or metacharacters in `git merge` arguments.** For example `git merge --no-ff "030-x"`, `git merge origin/030-x`, or `git merge '030-x;rm -rf /'`. The hook must resolve the source literally and never execute it. Pinned in T0: `test_pre_bash_merge_evidence_gate.sh` case "metachar branch treated literally".
2. **Compound commands.** For example `git checkout master && git merge 030-x`, where HEAD at hook time is still the feature branch. The hook only judges the current HEAD; it allows this and the skill layer covers it. Pinned in T0: case "compound command on non-main HEAD allowed".
3. **Re-running review-package.** A second run must overwrite the previous package for the same head rather than append to it. Pinned in T0: `test_review_package.sh` case "rerun overwrites".
4. **Lowercase `status: pass` or a trailing space in `evidence.md`.** Only the exact line `**Status:** PASS` counts. Pinned in T0: case "lowercase pass denied".
5. **Branch `0300-foo` or `30-foo`.** The spec number is the digits before the first `-`, compared numerically. Pinned in T0: case "numeric compare 0300 vs 029".

---

## Wave 0 — Task T0: Contract tests (sequential)

**Implements:** FR-1…FR-12 (contracts) | **Satisfies:** test side of every structural AC
**Files:**
- Create: `tests/hooks/test_pipeline_contracts.sh`
- Create: `tests/hooks/test_pre_bash_merge_evidence_gate.sh`
- Create: `tests/hooks/test_review_package.sh`

**Interfaces:**
- Consumes: `tests/hooks/helpers.sh` (`assert_eq`, `assert_empty`, `assert_contains`, `assert_json_field`, `assert_exit_nonzero`, `summarize`).
- Produces three contracts for later tasks:
  - `scripts/hooks/pre-bash-merge-evidence-gate.sh`: stdin = PreToolUse Bash payload; stdout = canonical deny JSON or empty.
  - `scripts/review-package.sh <spec-dir> <base> <head> [coverage-file]`: prints the package path. The package is written to `$(git rev-parse --absolute-git-dir)/sdd-review-package-<head7>.md`. Exits non-zero on an empty or non-descendant range.
  - Structural markers grepped by `test_pipeline_contracts.sh`, as listed below.

All three files fail now, which is expected. Commit: `test(030): add pipeline contract tests`.

```bash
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
has "$E" 'ledger\.md'                  "AC-5.1: ledger file"
has "$E" 'Rulings I made'              "AC-5.4: final rulings list"
has "$E" 'Task <N>: complete'          "AC-5.2: completion line format"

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
has skills/sdd-review/reference.md 'RED→GREEN'         "AC-6.7: fix pass proven by test"
has skills/sdd-review/reference.md 'minor \(deferred\)' "AC-6.8: minors deferred"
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
stale=$(cd "${ROOT}" && grep -rlE 'sdd-tasks|dispatching-parallel-agents|requesting-code-review|data-model-template|contracts-api-template' skills agents hooks scripts README.md CLAUDE.md .claude/CLAUDE.md 2>/dev/null | tr '\n' ' ')
assert_empty "${stale}"                "AC-12.4: no stale references"
assert_eq "$(jq -r .version "${ROOT}/.claude-plugin/plugin.json" 2>/dev/null)" "4.0.0" "AC-12.5: plugin.json 4.0.0"
assert_eq "$(jq -r '.plugins[0].version // .version' "${ROOT}/.claude-plugin/marketplace.json" 2>/dev/null)" "4.0.0" "AC-12.5: marketplace.json 4.0.0"
for m in feedback_sdd_execute_subagent_dispatch feedback_superpowers_consolidation_pattern feedback_sdd_execute_worktree_branch_rename feedback_exit_worktree_not_proactive; do
  has ".claude/memory/${m}.md" '030' "AC-12.6: ${m} notes feature 030"
done

summarize
```

```bash
#!/usr/bin/env bash
# tests/hooks/test_pre_bash_merge_evidence_gate.sh
set -uo pipefail  # intentionally omits -e: hook may be absent before T2
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/scripts/hooks/pre-bash-merge-evidence-gate.sh"

echo "--- test_pre_bash_merge_evidence_gate.sh ---"

TMP=$(mktemp -d); TMP_NOSDD=$(mktemp -d)
trap 'rm -rf "$TMP" "$TMP_NOSDD"' EXIT

git -C "$TMP" init -q -b master
git -C "$TMP" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
mkdir -p "$TMP/docs/specs/030-feat" "$TMP/docs/specs/029-old" "$TMP/docs/specs/0300-big"

make_input() {
  jq -n --arg cwd "$1" --arg cmd "$2" \
    '{"hook_event_name":"PreToolUse","session_id":"t1","cwd":$cwd,
      "tool_name":"Bash","tool_input":{"command":$cmd}}'
}
run() { CLAUDE_PLUGIN_ROOT="$PLUGIN_ROOT" bash "$SCRIPT" <<< "$(make_input "$1" "$2")" 2>/dev/null; }
EV="$TMP/docs/specs/030-feat/evidence.md"

# AC-9.2: deny when evidence missing
OUT=$(run "$TMP" "git merge 030-feat")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "AC-9.2: deny when evidence.md missing"
assert_contains "$OUT" "030-feat" "AC-9.2: denial names the spec"

# AC-9.3: deny when FAIL
printf '# Evidence\n\n**Status:** FAIL\n' > "$EV"
OUT=$(run "$TMP" "git merge --no-ff 030-feat")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "AC-9.3: deny when Status FAIL"

# Review Focus 4: lowercase pass is not PASS
printf '# Evidence\n\nstatus: pass\n' > "$EV"
OUT=$(run "$TMP" "git merge 030-feat")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "RF-4: lowercase pass denied"

# AC-9.4: allow when PASS
printf '# Evidence\n\n**Status:** PASS\n' > "$EV"
OUT=$(run "$TMP" "git merge 030-feat")
assert_empty "$OUT" "AC-9.4: allow when Status PASS"
OUT=$(run "$TMP" "git merge origin/030-feat")
assert_empty "$OUT" "RF-1: remote-prefixed source resolves to same spec"

# AC-9.5: unprefixed source allowed
OUT=$(run "$TMP" "git merge chore-release")
assert_empty "$OUT" "AC-9.5: unprefixed branch allowed"

# AC-9.6: legacy spec allowed
OUT=$(run "$TMP" "git merge 029-old")
assert_empty "$OUT" "AC-9.6: spec <=029 allowed"

# Review Focus 5: numeric compare
OUT=$(run "$TMP" "git merge 0300-big")
assert_json_field "$OUT" '.hookSpecificOutput.permissionDecision' "deny" "RF-5: 0300 compared numerically (>=030)"

# Review Focus 1: metacharacters treated literally
rm -f "$TMP/pwned"
OUT=$(run "$TMP" "git merge '030-feat;touch $TMP/pwned'")
[[ -e "$TMP/pwned" ]] && assert_eq executed literal "RF-1: metachar branch treated literally" || assert_eq ok ok "RF-1: metachar branch treated literally"

# AC-9.7 / RF-2: non-main HEAD allowed
rm -f "$EV"
git -C "$TMP" checkout -q -b 031-other
OUT=$(run "$TMP" "git checkout master && git merge 030-feat")
assert_empty "$OUT" "AC-9.7: non-main HEAD allowed (RF-2 compound command)"
git -C "$TMP" checkout -q master

# AC-9.9: non-merge command allowed
OUT=$(run "$TMP" "git status")
assert_empty "$OUT" "AC-9.9: non-merge command allowed"

# AC-9.8: no-op outside SDD project
OUT=$(run "$TMP_NOSDD" "git merge 030-feat")
assert_empty "$OUT" "AC-9.8: silent outside SDD project"

summarize
```

```bash
#!/usr/bin/env bash
# tests/hooks/test_review_package.sh
set -uo pipefail  # intentionally omits -e: script may be absent before T3
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SCRIPT="$PLUGIN_ROOT/scripts/review-package.sh"

echo "--- test_review_package.sh ---"

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
g() { git -C "$TMP" -c user.email=t@t -c user.name=t "$@"; }
g init -q -b master; g commit -q --allow-empty -m base
BASE=$(g rev-parse HEAD)
SPEC="$TMP/docs/specs/030-feat"; mkdir -p "$SPEC"
printf '# Spec\n\n- [ ] **AC-1.1** Given x When y Then z\n' > "$SPEC/spec.md"
printf '# Plan\n\n## Review Focus\n\n1. empty input\n' > "$SPEC/plan.md"
printf '# SDD ledger — plan: plan.md\nRuling: chose A — simpler — rework\n' > "$SPEC/ledger.md"
echo 'echo hi' > "$TMP/a.sh"; g add -A; g commit -q -m feat
HEAD_SHA=$(g rev-parse HEAD)
printf 'branches 9/10\n' > "$TMP/cov.txt"

OUT=$(cd "$TMP" && bash "$SCRIPT" "$SPEC" "$BASE" "$HEAD_SHA" "$TMP/cov.txt" 2>/dev/null); CODE=$?
assert_eq "$CODE" "0" "AC-6.1: exits 0 on valid range"
PKG="$OUT"
[[ -f "$PKG" ]] && assert_eq yes yes "AC-6.1: prints path of written package" || assert_eq none file "AC-6.1: prints path of written package"
C=$(cat "$PKG" 2>/dev/null)
assert_contains "$C" "a.sh"          "AC-6.1: package contains diff"
assert_contains "$C" "AC-1.1"        "AC-6.1: package contains spec"
assert_contains "$C" "Review Focus"  "AC-6.1: package contains Review Focus"
assert_contains "$C" "Ruling: chose A" "AC-6.1: package contains ledger rulings"
assert_contains "$C" "branches 9/10" "AC-6.1: package contains coverage output"

# RF-3: rerun overwrites
(cd "$TMP" && bash "$SCRIPT" "$SPEC" "$BASE" "$HEAD_SHA" "$TMP/cov.txt" >/dev/null 2>&1)
assert_eq "$(grep -c 'Ruling: chose A' "$PKG" 2>/dev/null)" "1" "RF-3: rerun overwrites, not appends"

# Bounded: no plan.md
mv "$SPEC/plan.md" "$TMP/plan.bak"
C=$(cd "$TMP" && cat "$(bash "$SCRIPT" "$SPEC" "$BASE" "$HEAD_SHA" 2>/dev/null)" 2>/dev/null)
assert_contains "$C" "bounded" "AC-6.1: bounded package notes mini-spec ACs replace plan"

# AC-6.2: empty range
rm -f "$(g rev-parse --absolute-git-dir)"/sdd-review-package-*
(cd "$TMP" && bash "$SCRIPT" "$SPEC" "$HEAD_SHA" "$HEAD_SHA" >/dev/null 2>&1); CODE=$?
assert_exit_nonzero "$CODE" "AC-6.2: empty range rejected"
assert_empty "$(find "$TMP/.git" -maxdepth 1 -name 'sdd-review-package-*')" "AC-6.2: no package written"

# AC-6.3: non-descendant head
g checkout -q -b side "$BASE"; g commit -q --allow-empty -m side
SIDE=$(g rev-parse HEAD)
(cd "$TMP" && bash "$SCRIPT" "$SPEC" "$HEAD_SHA" "$SIDE" >/dev/null 2>&1); CODE=$?
assert_exit_nonzero "$CODE" "AC-6.3: non-descendant range rejected"

summarize
```

---

## Wave 1 — five parallel tasks (disjoint files; each consumes only Wave 0)

### Task T1: Contract-level plan template

**Implements:** FR-1 | **Satisfies:** AC-1.1–AC-1.6, AC-12.2
**Files:**
- Modify: `skills/sdd-plan/SKILL.md`, `skills/sdd-plan/reference.md`, `skills/sdd-plan/template.md`, `tests/016-verify-skill-structure.sh`
- Delete: `skills/sdd-plan/data-model-template.md`, `skills/sdd-plan/contracts-api-template.md`

**Interfaces:**
- Consumes: the `test_pipeline_contracts.sh` Story 1 assertions.
- Produces: a template with header fields `**Spec:**`, `## Global Constraints`, `## Review Focus`, `## Wave 0`, and per-task fields `**Files:**`, `**Interfaces:**`, `**Test cases:**`, `**Implements:**`, `**Depends on:**`, `**Wave:**`.

**Test cases:**
- Every Story 1 assertion in the contract test passes.
- `tests/016` fails on a temp copy of the template with a fence inserted under a non-Wave-0 `##` heading. Add this as a self-check in 016 that runs against the real template.

**Notes:**
- Rewrite "No Placeholders" as described in ADR 030-contract-level-plans.
- Add the Review Focus self-review item.
- Replace the handoff with Parallel/Native plus a recommendation.
- Drop the quickstart section and the data-model/contracts steps.

### Task T2: Merge-gate hook

**Implements:** FR-9 (hook) | **Satisfies:** AC-9.2–AC-9.9, Review Focus 1, 2, 4, 5
**Files:**
- Create: `scripts/hooks/pre-bash-merge-evidence-gate.sh`
- Modify: `scripts/hooks/lib/detect-active-spec.sh`, `hooks/hooks.json`, `tests/hooks/test_lib.sh`

**Interfaces:**
- Consumes: `test_pre_bash_merge_evidence_gate.sh`.
- Produces a lib function `spec_dir_for_branch <cwd> <branch>`:
  - strips any `remote/` prefix;
  - takes the leading digits before the first `-`;
  - prints the matching `docs/specs/<digits>-*` dir, or nothing;
  - always exits 0.

**Test cases:**
- All cases in `test_pre_bash_merge_evidence_gate.sh` pass.
- New `test_lib.sh` cases for `spec_dir_for_branch`:
  - `030-x` → dir;
  - `origin/030-x` → dir;
  - `chore` → empty;
  - `030-x;rm` → never executed.
- `jq . hooks/hooks.json` succeeds.

**Notes:**
- Register the hook under PreToolUse `matcher: "Bash"` with timeout 5.
- Detect the command with a `[[ =~ ]]` match on `(^|[;&|[:space:]])git[[:space:]]+merge[[:space:]]`. The source is the last argument that does not start with `-`.
- Compare `10#${num} >= 30`.
- PASS means `grep -qxF '**Status:** PASS'`.

### Task T3: Review package script

**Implements:** FR-6 (packaging) | **Satisfies:** AC-6.1–AC-6.3, Review Focus 3
**Files:**
- Create: `scripts/review-package.sh`

**Interfaces:**
- Consumes: `test_review_package.sh`.
- Produces: `review-package.sh <spec-dir> <base> <head> [coverage-file]`:
  - prints one path, `$(git rev-parse --absolute-git-dir)/sdd-review-package-<head7>.md`;
  - the file is written fresh on every run (`>`);
  - sections, in order: `## Range`, `## Spec`, `## Plan` (or "bounded: no plan.md — acceptance criteria in spec govern"), `## Review Focus`, `## Rulings` (ledger `Ruling:` lines), `## Coverage`, `## Diff`;
  - exits 2 when `base == head` or when `git merge-base --is-ancestor base head` fails;
  - writes no file on error.

**Test cases:**
- All cases in `test_review_package.sh` pass.
- On a 5,000-line synthetic diff, the run time is under 10s. Record the measurement in the ledger.

### Task T4: Agent definitions

**Implements:** FR-3 (agents) | **Satisfies:** AC-3.1
**Files:**
- Create: `agents/implementer.md`, `agents/spec-challenger.md`
- Modify: `agents/code-reviewer.md` (change `model: inherit` to `opus`)

**Interfaces:**
- Consumes: the Story 3 assertions.
- Produces:
  - **`implementer`** (sonnet): TDD, runs the full suite, commits, and reports `DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED`. It may not spawn subagents. Body adapted from `skills/subagent-driven-development/implementer-prompt.md`.
  - **`spec-challenger`** (opus): read-only. Input is a spec path. Output is three lists: edge cases, missing contracts, questions, each tagged with the spec section it would change.
  - **`code-reviewer`** (opus): the body gains:
    - "Declined to judge" list;
    - reasonable-user grading;
    - Critical/Important/Minor severities;
    - re-running the test and coverage commands.

**Test cases:** the Story 3 agent assertions pass, and each file has valid frontmatter with `name`, `description`, and `model`.

### Task T5: Coverage configuration

**Implements:** FR-8 | **Satisfies:** AC-8.1–AC-8.4
**Files:**
- Modify: `.claude/memory/steering/test-strategy.md`, `skills/sdd-init/reference.md`

**Interfaces:**
- Consumes: the Story 8 assertions.
- Produces three steering fields under `## Coverage Expectations`, one per line as `` - `coverage-command`: … ``:
  - `coverage-command`;
  - `coverage-format` (`lcov|cobertura|gcovr-json|unsupported`);
  - `branch-threshold` (default 90).
  This repo uses `coverage-format: unsupported`, with the reason "Bash — no branch coverage tool".

**Test cases:**
- The Story 8 assertions pass.
- `sdd-init/reference.md` has a stack→suggestion table: C/C++ → `gcovr --json-summary` with `gcovr-json`; Python → `pytest --cov --cov-branch --cov-report=xml` with `cobertura`; JS/TS → `c8 --reporter=lcov` with `lcov`; Go/Bash → `unsupported`.
- The re-run / existing-project path has a step that reports "missing coverage fields".

---

## Wave 2 — three parallel tasks (consume Wave 1)

### Task T6: Execute — waves, Native mode, ledger

**Implements:** FR-2, FR-3 (dispatch), FR-4, FR-5 | **Satisfies:** AC-2.1–AC-2.9, AC-3.2, AC-3.4, AC-4.1–AC-4.4, AC-5.1–AC-5.5
**Files:**
- Modify: `skills/sdd-execute/SKILL.md`, `skills/sdd-execute/reference.md`, `skills/subagent-driven-development/SKILL.md`
- Delete: `skills/subagent-driven-development/implementer-prompt.md` (moved to `agents/implementer.md`), `skills/dispatching-parallel-agents/`

**Interfaces:**
- Consumes:
  - `agents/implementer.md` (T4);
  - `Wave`/`Depends on` plan fields (T1);
  - the final review entry point `sdd-superpowers:sdd-review` (T7). It is referenced by name only; the skill already exists.
- Produces:
  - ledger format: first line `# SDD ledger — plan: <path>`, then `Wave <k>: check — files disjoint: yes/no; deps earlier-wave: yes/no`, `Task <N>: complete (commits <base7>..<head7>, tests: <cmd> → <result>)`, and `Ruling: <decision> — <why> — <cost if wrong>`;
  - the final-message section "Rulings I made".

**Test cases:**
- The Story 2/4/5 contract assertions pass.
- `sdd-execute` frontmatter has no `model`.
- No dispatch text in the three files lacks an agent name or an explicit model. Verify by grep of "dispatch" lines, recorded in the ledger.
- The worktree sandbox-denied fallback is documented, from the spec's Error Scenarios.

**Notes:**
- Remove Step 4b (the 026 follow-up loop).
- Native mode lifts the "never implement directly" HARD-GATE only when the user selected it.

### Task T7: Review, evidence, merge gate in skill

**Implements:** FR-6, FR-7, FR-9 (skill) | **Satisfies:** AC-6.4–AC-6.11, AC-7.1–AC-7.6, AC-9.1, AC-12.3
**Files:**
- Modify: `skills/sdd-review/SKILL.md`, `skills/sdd-review/reference.md`, `skills/finishing-a-development-branch/SKILL.md` and `reference.md`, `skills/receiving-code-review/SKILL.md` and `reference.md` (references only), `.claude/memory/steering/team-practices.md` (Code Review line)
- Create: `skills/sdd-review/evidence-template.md`
- Delete: `skills/requesting-code-review/`

**Interfaces:**
- Consumes: `scripts/review-package.sh` (T3), `agents/code-reviewer.md` (T4), steering coverage fields (T5).
- Produces:
  - **evidence template:** `**Status:** FAIL` line, then `## Acceptance Criteria` (AC | test file:line | command | output excerpt | SHA), `## Diff Branch Coverage`, `## Uncovered Branches`, `## Rulings`, `## Deferred Minors`, `## User Approval`;
  - **PASS rule:** coverage ≥ threshold, every uncovered branch resolved, and user approval — verbatim from FR-7.

**Test cases:**
- The Story 6/7 and AC-9.1 contract assertions pass.
- `sdd-review` description covers ad hoc "review my code" requests (AC-6.11).
- The reference states "no re-review, no second fix pass" (AC-6.10).

### Task T8: Front-end — classification, intent-first, challenger

**Implements:** FR-3 (pins), FR-10, FR-11 | **Satisfies:** AC-3.3, AC-10.1–AC-10.6, AC-11.1–AC-11.7
**Files:**
- Modify: `skills/sdd-workflow/SKILL.md`, `skills/sdd-workflow/routing.md`, `skills/sdd-brainstorm/SKILL.md`, `skills/sdd-brainstorm/reference.md`, `skills/sdd-specify/SKILL.md`, `skills/sdd-specify/reference.md`, `skills/sdd-specify/template.md`

**Interfaces:**
- Consumes: `agents/spec-challenger.md` (T4), and the T1 handoff wording (Parallel/Native) for bounded → Native.
- Produces:
  - `## Design and Contracts` section in the spec template;
  - a bounded mini-spec form in `sdd-specify/reference.md` (Problem, Acceptance Criteria, Contracts, Out of Scope);
  - classification wording "spike | bounded | architectural".

**Test cases:**
- The Story 10/11 and AC-3.3 contract assertions pass.
- `sdd-specify` frontmatter has `model: opus`.
- The routing map no longer lists `dispatching-parallel-agents` or `requesting-code-review`.
- Step 8 handoff in `sdd-specify/reference.md` no longer offers `sdd-review` spec mode.

---

## Wave 3 — Task T9: Cuts and release (sequential)

**Implements:** FR-12 | **Satisfies:** AC-12.1, AC-12.4–AC-12.6
**Files:**
- Delete: `skills/sdd-tasks/`
- Modify:
  - `README.md`, `CLAUDE.md`, `.claude/CLAUDE.md`;
  - `tests/016-verify-skill-structure.sh` (drop `requesting-code-review` from `PHASE1_SKILLS`);
  - `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` → 4.0.0;
  - `CHANGELOG.md`;
  - the four memory entries and `.claude/memory/MEMORY.md` index lines.

**Interfaces:**
- Consumes: every earlier wave.
- Produces: no new interfaces.

**Test cases:**
- The Story 12 contract assertions pass, including an empty stale-reference grep.
- `jq .` passes on both manifests.

---

## Wave 4 — Task T10: Integration verification and feature-030 evidence (Native, controller)

**Implements:** all FRs | **Satisfies:** AC-1.7, AC-2.9, final gate for 030

- [ ] **Run the suite:** `bash tests/hooks/run_all.sh && bash tests/016-verify-skill-structure.sh`. Expected: every test file passes, and the output reads "All N skills pass structural validation."
- [ ] **Check the manifests:** `jq . hooks/hooks.json .claude-plugin/plugin.json .claude-plugin/marketplace.json`. Expected: valid JSON.
- [ ] **Check history is linear:** `git log --merges <merge-base>..HEAD`. Expected: empty (AC-2.9).
- [ ] **Re-plan spec 028 once (AC-1.7):** dispatch a Sonnet agent with the new `sdd-plan` template, writing to a scratch path outside the repo. Then `wc -w` the result. Expected: at most 50% of the original plan's word count (spec v1.0.1).
- [ ] **Run the final review:** run `sdd-review` on the branch, then the fix pass, then write `docs/specs/030-lean-parallel-evidence-pipeline/evidence.md`. Coverage is `unsupported` (Bash), so every changed branch is enumerated by hand. The status becomes PASS only after the user approves the rulings.
- [ ] **Hand off:** `finishing-a-development-branch`.

## Quickstart Validation

1. On branch `030-lean-parallel-evidence-pipeline` with `evidence.md` at FAIL:
   - pipe `{"cwd":"<repo>","tool_name":"Bash","tool_input":{"command":"git merge 030-lean-parallel-evidence-pipeline"}}` into the hook from master in a scratch clone;
   - expect a deny JSON.
2. Set `**Status:** PASS` and run the same command again. Expect empty output.
3. Run `bash scripts/review-package.sh docs/specs/030-lean-parallel-evidence-pipeline "$(git merge-base master HEAD)" HEAD`. Expect a path under `.git/`.
