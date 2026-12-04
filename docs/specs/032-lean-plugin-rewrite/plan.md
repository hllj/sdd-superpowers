# Implementation Plan: Lean Plugin Rewrite (v6.0.0)

**Goal:** Rebuild sdd-superpowers as 13 lean skills on top of a tested `bin/sdd` CLI. The 3 agents get pinned tools, all 8 hooks keep their behaviour while sharing `scripts/lib/`, and tests check structure and behaviour instead of wording. The user works only in chat.
**Spec:** docs/specs/032-lean-plugin-rewrite/spec.md
**Decisions:** docs/adr/032-lean-skill-format.md, docs/adr/032-sdd-cli.md, docs/adr/032-agent-dispatch-briefs.md
**Created:** 2026-12-04

## Context

v5.0.0 has several problems:

- **Bulk:** about 16k SKILL.md words.
- **Duplication:** the same rules are restated across skill pairs.
- **Fragile procedures:** steps such as writing progress lines are done by hand, and the grammar broke twice in 031.
- **Loose agent contracts.**
- **Wording-locked tests.**

This plan delivers the 11 stories of spec 032 in:

- one contract wave (T0);
- a CLI and agents wave (T1–T6);
- a hooks, skills and docs wave (T7–T14);
- an integration verification wave.

**Live dogfood note.** This session loads its skills and hooks from this repository. After Wave 2 integration, later phases (review, finish) run on the *new* lean skills and hooks. That is intended, because it is the first real use of v6. The suite must be green between every integration.

## Global Constraints

- **Bash:** follow `.claude/rules/bash-scripting.md`.
  - `#!/usr/bin/env bash` plus `set -euo pipefail` in executables. Libraries are sourced and carry no `set`.
  - Quote every variable as `"${var}"`, use `[[ ]]`, declare `local` variables.
  - No `eval`, and never parse `ls` output.
  - Arguments and file contents are data and are never executed.
- **Hooks:** follow `.claude/rules/hook-scripts.md`.
  - Read input with `INPUT=$(cat)` and call `detect_sdd_project "$CWD" || exit 0` first.
  - Shared logic lives in `scripts/lib/`. Hooks run in under 5s, and gate hooks do not write files.
- **Tests:** follow `.claude/rules/test-scripts.md`.
  - Source `helpers.sh` first and label every assertion.
  - Keep fixtures in `tests/hooks/fixtures/` or `tests/cli/fixtures/`, and remove temp dirs in a `trap`.
  - End with `summarize`, and include at least one negative case per file.
- **Exit codes** for every `sdd` subcommand:
  - 0 means success or an informational skip;
  - 1 means a check failed or a precondition is unmet;
  - 2 means a usage error;
  - every failure prints a one-line reason to stderr.
- **Always exit 0:** `sdd status` and `sdd steering` exit 0 in every non-usage case.
- **Progress grammar and Resume Table:** spec 031, Design and Contracts, verbatim. The separator is ` — ` (U+2014).
- **Skill shape** (spec FR-1):
  - Frontmatter: `name`, a `description` starting "Use when", `model`/`effort` exactly as pinned today, and `allowed-tools` only on `sdd-workflow`.
  - One H1, then `## Steps` (numbered), `## Gates` (one line per rule) and `## References` (one line per file, saying when to read it).
  - Word limits: SKILL.md ≤250, the 3 discipline skills ≤300, each `references/*.md` ≤800. `templates/` is exempt.
  - No `<examples>`, When to Use, Constraints or Error Handling sections, and no "REQUIRED READING".
- **Single statement of rules:** each Load-Bearing Rule (spec table) is stated only in its owning skill. Other skills name the owner instead of restating it.
- **Agent-facing CLI:** skills phrase every `sdd` call as an agent step and report results in plain language (spec FR-6). Skills call bare `sdd`.
  - In this repository the controller and implementers run `bin/sdd` by its repo path, because the installed plugin cache is v5.
- **Progress lines in writer skills:** each writer skill keeps its progress templates in a `### Progress lines` subsection of one of its reference files. The writer skills are workflow, brainstorm, specify, plan, execute, review, finishing and session-wrap. Each template is written as the `sdd progress add` line it appends.
- **Suite command:** `bash tests/hooks/run_all.sh`. The expected last line is `=== TOTAL: N files passed, 0 files failed ===`.
  - Also run `jq .` on `hooks/hooks.json`, `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`.
  - Also run `shellcheck --severity=warning bin/sdd scripts/lib/*.sh scripts/hooks/*.sh` if shellcheck is installed.

## Review Focus

1. **Grammar validator.** It must reject every bad line without touching the file, and accept every valid 031 fixture. A wrong validator corrupts the log that resume and 033 depend on.
   Pinned in T1: `test_sdd_progress.sh` "invalid line leaves file byte-identical" and "all valid 031 fixtures lint clean".
2. **Merge gate.** Behaviour must be identical after the tokenizer and evidence logic are extracted. A regression lets an unevidenced merge through.
   Pinned in T7: the existing `test_pre_bash_merge_evidence_gate.sh` cases, plus "chained cd && git merge still denied".
3. **`sdd new` atomicity.** It must never leave partial state, a duplicate number or a duplicate slug.
   Pinned in T2: `test_sdd_new.sh` "existing branch → exit 1, nothing created" and "number considers remote-tracking branches".
4. **Injected commands never fail.** A non-zero exit from `sdd status` or `sdd steering` aborts the skill that injects it.
   Pinned in T2 and T3: "status outside SDD project exits 0 with Spec: none" and "steering with no steering dir exits 0 empty".
5. **Merges keep every load-bearing rule.** Rules must survive the skill merges and stay stated once.
   Pinned in T0: `test_structure.sh` "each owner's Gates names its hard-gate keyword" and "no Gates keyword restated outside its owner".

## Wave 0: Contracts and Stubs

### Task T0: Move the library, add CLI stubs, add failing tests, remove prose tests

**Implements:** FR-3, FR-5 (move), FR-7 (test layout) | **Satisfies:** test side of every AC

**Files:**
- **Move with `git mv`:** `scripts/hooks/lib/detect-active-spec.sh` → `scripts/lib/detect-active-spec.sh`, and `scripts/hooks/lib/progress.sh` → `scripts/lib/progress.sh`.
  - Update the `source` lines in all 8 `scripts/hooks/*.sh` to `"${SCRIPT_DIR}/../lib/…"`.
  - Update the library paths in `tests/hooks/test_lib.sh` and `tests/hooks/test_progress_lib.sh`.
  - Behaviour is unchanged.
- **Create:** `bin/sdd` (the real dispatcher, below).
- **Create stubs:** `scripts/lib/progress-grammar.sh`, `status.sh`, `new.sh`, `brief.sh`, `steering.sh`, `evidence.sh`, `lint.sh`, `shell-words.sh`, `review-package-lib.sh`.
- **Create failing tests:**
  - `tests/cli/helpers.sh`: sources `../hooks/helpers.sh`, adds `run_sdd <args…>` and repo-fixture builders.
  - `tests/cli/test_sdd_status.sh`, `test_sdd_new.sh`, `test_sdd_progress.sh`, `test_sdd_brief.sh`, `test_sdd_steering.sh`, `test_sdd_evidence.sh`, `test_sdd_lint.sh`.
  - `tests/test_structure.sh`.
  - Fixtures go under `tests/cli/fixtures/`: a plan with Global Constraints, T1 and T3, plus plans with a missing Test cases field and with 6 Review Focus entries. Also steering files, and lint-defect skill dirs, one defect each.
- **Move:** `tests/hooks/test_review_package.sh` → `tests/cli/test_sdd_review_package.sh`, now calling `bin/sdd review-package`.
- **Modify:** `tests/hooks/run_all.sh` to also run `tests/cli/test_*.sh`, `tests/test_structure.sh` and `bin/sdd lint skills`. Each counts as one file in the total.
- **Delete:** `tests/hooks/test_pipeline_contracts.sh`, `tests/hooks/test_progress_contracts.sh`, `tests/016-verify-skill-structure.sh`, `tests/hooks/test_skill_structure_016.sh`.
  - The test-local `valid_progress_line` cases from `test_progress_contracts.sh` move into `test_sdd_progress.sh` as fixtures and cases.

**Interfaces:**
- Consumes: the existing `scripts/hooks/lib/*` functions, unchanged.
- Produces: `bin/sdd` and the library signatures below. Each library has a header comment documenting them, and the stubs `return 1`, or `return 0` where a function must always succeed.

```bash
#!/usr/bin/env bash
# bin/sdd — agent-facing SDD helper. See docs/contributing.md. Exit: 0 ok, 1 check failed, 2 usage.
set -euo pipefail
SDD_ROOT="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
export SDD_ROOT
for lib in detect-active-spec progress progress-grammar status new brief steering evidence lint review-package-lib; do
  # shellcheck source=/dev/null
  source "${SDD_ROOT}/scripts/lib/${lib}.sh"
done
usage() { echo "usage: sdd <status|new|progress add|brief|review-package|evidence-check|steering|lint> …" >&2; exit 2; }
cmd="${1:-}"; [[ -n "${cmd}" ]] || usage; shift
case "${cmd}" in
  status)         [[ $# -eq 0 ]] || usage; status_print "${PWD}" ;;
  new)            [[ $# -eq 1 ]] || usage; spec_new "${PWD}" "$1" ;;
  progress)       [[ "${1:-}" == "add" && $# -eq 3 ]] || usage; progress_add "$2" "$3" ;;
  brief)          [[ $# -eq 2 ]] || usage; brief_write "$1" "$2" ;;
  review-package) [[ $# -ge 3 && $# -le 4 ]] || usage; review_package "$@" ;;
  evidence-check) [[ $# -eq 1 || ( $# -eq 3 && "$2" == "--ref" ) ]] || usage
                  evidence_status "${PWD}" "$1" "${3:-}" ;;
  steering)       [[ $# -eq 1 ]] || usage; steering_print "${PWD}" "$1" ;;
  lint)           case "${1:-}" in
                    skills)   lint_skills "${2:-${SDD_ROOT}/skills}" ;;
                    plan)     [[ $# -eq 2 ]] || usage; lint_plan "$2" ;;
                    memory)   [[ $# -eq 2 ]] || usage; lint_memory "$2" ;;
                    progress) [[ $# -eq 2 ]] || usage; progress_lint "$2" ;;
                    *) usage ;;
                  esac ;;
  *) usage ;;
esac
```

```bash
# scripts/lib/progress-grammar.sh — source only. Spec 031 grammar.
#   progress_check_line [--template] <line>  exit 0 valid; exit 1 + reason on stdout.
#                                            --template: each <…> token matches any field or enum value.
#   progress_add <spec_dir> <line>           validate, then append; creates progress.md with the identity line if
#                                            absent; duplicate "<p> — started" → stderr "skipped: duplicate started",
#                                            exit 0; invalid → stderr reason, exit 1, file untouched; missing dir → exit 1
#   progress_lint <file>                     line 1 must be the identity line; blank lines allowed; prints
#                                            "<file>:<n>: <reason>" per bad line; exit 0 clean, 1 otherwise
progress_check_line() { return 1; }
progress_add()        { return 1; }
progress_lint()       { return 1; }

# scripts/lib/detect-active-spec.sh — ADD (existing functions unchanged):
#   active_spec_strict <cwd>   prints the docs/specs/<NNN>-* dir whose NNN equals the current branch's leading
#                              digits; empty if none, no number, detached, or no repo. Always exit 0. No mtime fallback.
active_spec_strict() { return 0; }

# scripts/lib/status.sh
#   status_next <spec_dir>   prints the Resume Table skill, "none" (finished), or "unknown" (no progress.md, identity
#                            only, or unrecognised phase); reads **Type:** in spec.md for the specify-complete row
#   status_print <cwd>       prints the 4-line Status Format (spec 032); always exit 0
status_next()  { echo unknown; }
status_print() { printf 'Spec: none\nPhase: none\nHandoff: none\nNext: none\n'; }

# scripts/lib/new.sh
#   spec_next_number <cwd>   prints the 3-digit max(NNN over docs/specs/*, local and remote-tracking branch names) + 1
#   spec_new <cwd> <slug>    order: slug check (exit 2) → number → slug exists under any number (exit 1) → on
#                            main/master create+switch branch NNN-slug (exit 1 if it exists or fails) → mkdir +
#                            identity line → print dir. Detached HEAD or no repo → exit 1. Never commits.
spec_next_number() { return 1; }
spec_new()         { return 1; }

# scripts/lib/brief.sh
#   main_root <cwd>                prints the absolute parent of `git rev-parse --path-format=absolute --git-common-dir`
#   brief_write <plan> <task_id>   writes <main_root>/.sdd/<NNN-slug>/briefs/<id>.md (Global Constraints + the
#                                  "### Task <id>:" section up to the next ### or ## heading), creates reports/,
#                                  deletes reports/<id>.md, prints "brief: <path>" and "report: <path>"; exit 1 if
#                                  the plan or task is missing (nothing written)
main_root()   { return 1; }
brief_write() { return 1; }

# scripts/lib/steering.sh
#   steering_print <cwd> <skill>   for each .claude/memory/steering/*.md whose loaded-by lists <skill>: prints
#                                  "=== <path> ===" then the content; always exit 0
steering_print() { return 0; }

# scripts/lib/evidence.sh
#   evidence_status <repo> <spec_dir> [ref]   reads <spec_dir>/evidence.md from the working copy, or from <ref>'s
#                                             tree via git show; exit 0 iff a line equals "**Status:** PASS"; else
#                                             exit 1 with stdout "no evidence.md" | "Status FAIL" | "no Status line"
evidence_status() { return 1; }

# scripts/lib/lint.sh
#   lint_skills [dir]    checks every <dir>/*/SKILL.md and references/*.md (spec FR-1 rules, link and skill-name
#                        resolution); prints "<file>: <rule>"; exit 0/1
#   lint_plan <file>     task fields, no fences outside "## Wave 0", Review Focus ≤5; prints "<file>: <rule>"; exit 0/1
#   lint_memory <file>   the same issue strings post-write-memory-validate.sh emits today; exit 0/1
#   body_words <file>    prints the wc -w count of the file with its YAML frontmatter removed
lint_skills() { return 1; }
lint_plan()   { return 1; }
lint_memory() { return 1; }
body_words()  { return 1; }

# scripts/lib/shell-words.sh
#   shell_words <cmd>   fills global array SHELL_WORDS with the words of <cmd>, with SHELL_WORDS_SEP ($'\x01')
#                       between command segments; same tokenisation as pre-bash-merge-evidence-gate.sh today
SHELL_WORDS_SEP=$'\x01'
shell_words() { SHELL_WORDS=(); return 1; }

# scripts/lib/review-package-lib.sh
#   review_package <spec_dir> <base> <head> [coverage_file]   same behaviour, output and exit codes as
#                                                             scripts/review-package.sh today
review_package() { return 1; }
```

**Test cases.** Every case below is new and fails against the stubs. Cases pinning Review Focus items are marked RF.

`test_sdd_progress.sh` (T1):
- "valid line of each prefix appends"
- "invalid line leaves file byte-identical" (RF1). Covers an unknown prefix, a missing field, a bad enum, a bad date, a ` — ` inside free text, an embedded newline, and the `Final:` line from `progress_bad_line.md`.
- "duplicate started skipped, exit 0, notice on stderr"
- "missing progress.md created with identity line"
- "all valid 031 fixtures lint clean" (RF1)
- "bad_line fixture lint names line number"
- "template mode accepts `<…>` fields"
- "usage error exits 2"

`test_sdd_status.sh` (T2):
- "status prints 4-line format"
- "each Resume Table row maps to Next"
- "specify complete with Type bounded → sdd-execute (Native)"
- "specify complete without Type → sdd-plan"
- "stale handoff marked stale"
- "status outside SDD project exits 0 with Spec: none" (RF4)
- "master branch → Spec: none despite spec dirs"
- "numbered branch without dir → Spec: none"
- "identity-only → Next unknown"
- "finished → Next none"
- "2000-line progress under 1s"

`test_sdd_new.sh` (T2):
- "on master creates dir, identity, branch and prints dir"
- "on other branch stays and warns on name mismatch"
- "invalid slug exits 2, nothing created"
- "existing branch → exit 1, nothing created" (RF3)
- "number considers remote-tracking branches" (RF3)
- "existing slug under another number → exit 1"
- "detached HEAD → exit 1"
- "outside git repo → exit 1"
- "no commit made"

`test_sdd_brief.sh` (T3):
- "brief contains Global Constraints and task section only"
- "paths keyed by spec dir and absolute"
- "old report deleted"
- "run inside linked worktree writes to main checkout"
- "unknown task → exit 1, nothing written"
- "missing plan → exit 1"

`test_sdd_steering.sh` (T3):
- "prints only matching files with === headers"
- "steering with no steering dir exits 0 empty" (RF4)
- "no match exits 0 empty"
- "usage error exits 2"

`test_sdd_evidence.sh` (T4):
- "PASS exits 0"
- "missing → no evidence.md"
- "FAIL → Status FAIL"
- "no status line → no Status line"
- "--ref reads committed tree, not working copy"
- "usage error exits 2"

`test_sdd_review_package.sh` (T4): every existing case, retargeted to `bin/sdd review-package`.

`test_sdd_lint.sh` (T5):
- "lint skills on each defect fixture exits 1 naming file and rule". The defect fixtures are: over the word limit, no `## Gates`, a bad description, a broken link, an unknown skill reference, and a reference file over 800 words.
- "clean fixture skill exits 0"
- "lint plan: 031 plan.md clean"
- "lint plan: fence outside Wave 0 → 1"
- "lint plan: missing Test cases → 1"
- "lint plan: 6 Review Focus → 1"
- "lint memory: same issues as hook for each memory fixture"
- "body_words excludes frontmatter"

`tests/test_structure.sh`. The owning task of each case is noted in brackets.
- "exactly 13 skill dirs" [T8–T13]
- "SKILL.md word limits and total ≤4000" [T8–T13]
- "removed skill names absent from shipped paths" [T8–T14]
- "writing-skills is repo-local only" [T13]
- "discipline skills have Iron Law, numbered steps, Red flags" [T12]
- "test-pressure and visual companion files absent" [T9, T12]
- "find-polluter.sh and condition-based-waiting-example.ts present and linked" [T12]
- "visual-mockups reference exists" [T9]
- "sdd-init templates present, no settings.json" [T8]
- "workflow injects status with allowed-tools" [T8]
- "brainstorm and specify call sdd new" [T9]
- "dispatch shape only in sdd-execute/references/dispatch.md" [T10]
- "steering lookup procedure absent from skills" [T8–T13]
- "every Progress lines template valid" [T8–T12], run through `progress_check_line --template`
- "each owner's Gates names its hard-gate keyword" (RF5) [T8–T12]. This is a small keyword table, one keyword per Load-Bearing hard gate. For example `sdd-plan` → "Approved", `finishing` → "evidence-check", `sdd-execute` → "main", `sdd-review` → "one fix pass".
- "no Gates keyword restated outside its owner" (RF5) [T8–T12]
- "no skill tells the user to run sdd" [T8–T13]. Fails on any line matching `(ask|tell) the user to run|(you|user) (should |must )?run .*\bsdd ` in a shipped `.md` file.
- "plan skill has no approval wait and posts a ≤10-line summary" [T10]
- "agent frontmatter pins" [T6]: implementer sonnet with `disallowedTools: Agent`; spec-challenger opus with `Read, Grep, Glob`; code-reviewer opus with `Read, Grep, Glob, Bash` and a one-line description.
- "implementer reply contract ≤15 lines" [T6]
- "PRD reviewer template names model: sonnet" [T9]
- "skill model pins unchanged" [T8–T12]
- "hooks.json: same 8 scripts, anchored SubagentStart matcher" [T7]
- "scripts/hooks/lib and scripts/review-package.sh absent" [T0, T4]
- "versions equal and 6.0.0" [T14]
- "CHANGELOG 6.0.0 BREAKING items" [T14]
- "README Requirements has min version, no sdd command list in usage" [T14]
- "contributing documents the 8 subcommands" [T14]
- ".gitignore has .sdd/" [T14]
- "evidence template sections and starts FAIL" [T11]
- "test-strategy steering template has coverage keys" [T8]

`test_subagent_start.sh` gets these new cases, owned by T7:
- "agent_type Explore → no output"
- "agent_type my-code-reviewer → no output"
- "agent_type sdd-superpowers:implementer → context"
- "no agent_type → unchanged"

New fixtures go in `tests/hooks/fixtures/subagent_start_<type>_input.json`.

`test_pre_bash_merge_evidence_gate.sh` gets a new case owned by T7: "chained cd && git merge still denied" (RF2).

**Done when:**
- The suite runs, and every pre-existing hook test case passes after the library move.
- Every new case above fails.
- Commit: `test(032): move lib, add sdd CLI stubs and contract tests, drop prose-grep tests`.

**Depends on:** nothing
**Wave:** 0

## Wave 1: CLI and agents

These six tasks touch disjoint files. They consume only the T0 signatures.

### Task T1: Progress grammar, `progress add`, `lint progress`

**Files:** Modify `scripts/lib/progress-grammar.sh`.
**Interfaces:**
- Consumes: the T0 signatures, and `progress_last_phase` from `scripts/lib/progress.sh`.
- Produces: working `progress_check_line`, `progress_add` and `progress_lint` with the T0 signatures.

**Test cases:** every `test_sdd_progress.sh` case from T0, including the RF1 cases.
**Implements:** FR-3 | **Satisfies:** AC-5.1, AC-5.2, AC-5.3, AC-5.4, AC-5.5
**Depends on:** Wave 0
**Wave:** 1

### Task T2: `status` and `new`

**Files:**
- Modify `scripts/lib/status.sh` and `scripts/lib/new.sh`.
- Modify `scripts/lib/detect-active-spec.sh`, to add `active_spec_strict` only. Existing functions stay byte-identical.

**Interfaces:**
- Consumes: `progress_file`, `progress_last_phase`, `progress_last_handoff` and `progress_is_finished` from `scripts/lib/progress.sh`, and the Resume Table.
- Produces: working `status_next`, `status_print`, `spec_next_number`, `spec_new` and `active_spec_strict`.

**Test cases:** every `test_sdd_status.sh` and `test_sdd_new.sh` case from T0, including the RF3 and RF4 cases. All existing `test_lib.sh` cases stay green.
**Implements:** FR-3 | **Satisfies:** AC-3.1, AC-3.2, AC-3.3, AC-3.4, AC-3.7, AC-4.1, AC-4.2, AC-4.3, AC-4.4, AC-4.6, AC-4.7, AC-4.8, AC-4.9
**Depends on:** Wave 0
**Wave:** 1

### Task T3: `brief` and `steering`

**Files:** Modify `scripts/lib/brief.sh` and `scripts/lib/steering.sh`.
**Interfaces:**
- Consumes: the T0 signatures.
- Produces: working `main_root`, `brief_write` and `steering_print`.

**Test cases:** every `test_sdd_brief.sh` and `test_sdd_steering.sh` case from T0, including the RF4 steering case.
**Implements:** FR-3, FR-4 | **Satisfies:** AC-6.1, AC-6.2, AC-6.3, AC-8.1
**Depends on:** Wave 0
**Wave:** 1

### Task T4: `evidence-check` and `review-package`

**Files:**
- Modify `scripts/lib/evidence.sh` and `scripts/lib/review-package-lib.sh`. The body of `scripts/review-package.sh` moves into `review_package` unchanged.
- Delete `scripts/review-package.sh`.

**Interfaces:**
- Consumes: the T0 signatures.
- Produces: working `evidence_status` and `review_package`.

**Test cases:** every `test_sdd_evidence.sh` and `test_sdd_review_package.sh` case, plus `test_structure.sh` "scripts/hooks/lib and scripts/review-package.sh absent".
**Implements:** FR-3 | **Satisfies:** AC-7.1, AC-7.2, AC-7.3
**Depends on:** Wave 0
**Wave:** 1

### Task T5: `lint skills`, `lint plan`, `lint memory`

**Files:** Modify `scripts/lib/lint.sh`.
**Interfaces:**
- Consumes: the T0 signatures, and the issue strings from `scripts/hooks/post-write-memory-validate.sh` (copied exactly).
- Produces: working `lint_skills`, `lint_plan`, `lint_memory` and `body_words`.
  - Discipline skills, with the 300-word limit: `test-driven-development`, `systematic-debugging`, `verification-before-completion`.

**Test cases:** every `test_sdd_lint.sh` case from T0.
**Note:** `bin/sdd lint skills` on the real `skills/` stays red until Wave 2. It is owned by T8–T13.
**Implements:** FR-1 (enforcement), FR-3 | **Satisfies:** AC-1.2 (tool), AC-1.4, AC-8.3, AC-8.4 (lib side)
**Depends on:** Wave 0
**Wave:** 1

### Task T6: Agents

**Files:** Modify `agents/implementer.md`, `agents/spec-challenger.md` and `agents/code-reviewer.md`.
**Interfaces:**
- Consumes: the dispatch shape from spec Design and Contracts, and the Brief Output Format.
- Produces the agent frontmatter and bodies:
  - **`implementer`:** `model: sonnet`, `disallowedTools: Agent`. The body says: read the brief at the given absolute path first; work in the worktree; Step 0 base-SHA alignment as today; TDD; full suite; commit. It writes the full report to the given report path and replies in at most 15 lines (Status, commits, a one-line test result, concerns, report path). It never writes `progress.md`.
  - **`spec-challenger`:** `model: opus`, `tools: Read, Grep, Glob`. The body has the three lists, kept short.
  - **`code-reviewer`:** `model: opus`, `tools: Read, Grep, Glob, Bash`, and a one-line description that starts "Use when". The body is rewritten around the review package: re-run tests and coverage, the AC→test matrix, a verdict per Review Focus entry, findings graded Critical/Important/Minor, uncovered changed branches, and "Declined to judge".

**Test cases:** `test_structure.sh` "agent frontmatter pins" and "implementer reply contract ≤15 lines".
**Implements:** FR-4 | **Satisfies:** AC-6.5, AC-7.6, AC-9.1
**Depends on:** Wave 0
**Wave:** 1

## Wave 2: Hooks, skills, docs

These eight tasks touch disjoint files. They consume the Wave 1 libraries and the `sdd` contracts.

### Task T7: Hooks on shared libraries

**Files:**
- Modify all 8 files in `scripts/hooks/*.sh`.
- Modify `hooks/hooks.json`, to add the SubagentStart matcher only.
- Modify `tests/hooks/test_subagent_start.sh` and `tests/hooks/test_pre_bash_merge_evidence_gate.sh`, adding cases only.
- Add the new `tests/hooks/fixtures/subagent_start_*_input.json` fixtures.

**Interfaces:**
- Consumes: `shell_words` (implemented here in `scripts/lib/shell-words.sh`, which this task also owns), `evidence_status` (T4), `lint_memory` (T5), and the `progress.sh`/`detect-active-spec.sh` functions.
- Produces:
  - **`pre-bash-merge-evidence-gate.sh`:** ≤60 lines. It uses `shell_words` and `evidence_status "${repo}" "${spec_dir}" "${head}"`, and keeps the rules for features ≥030, main/master only, and the deny message.
  - **`subagent-start.sh`:** emits nothing unless `.agent_type` is absent or matches `^(sdd-superpowers:)?(implementer|spec-challenger|code-reviewer)$`.
  - **`post-write-memory-validate.sh`:** delegates its checks to `lint_memory`, with the same output.
  - **Other hooks:** behaviour unchanged.
  - **`hooks.json`:** SubagentStart matcher `^(sdd-superpowers:)?(implementer|spec-challenger|code-reviewer)$`.

**Test cases:**
- Every pre-existing case in the remaining `tests/hooks/test_*.sh` stays green.
- The T0 cases "agent_type Explore → no output", "agent_type my-code-reviewer → no output", "agent_type sdd-superpowers:implementer → context", "no agent_type → unchanged", and "chained cd && git merge still denied" (RF2).
- `test_structure.sh` "hooks.json: same 8 scripts, anchored SubagentStart matcher".

**Implements:** FR-5 | **Satisfies:** AC-3.6, AC-7.4, AC-7.7 (hook side), AC-8.4, AC-9.2, AC-9.3, AC-10.1, AC-10.2
**Depends on:** T4, T5
**Wave:** 2

### Task T8: Workflow, init, integrations

**Files:**
- Rewrite `skills/sdd-workflow/`. It has a SKILL.md plus `references/routing.md`, `references/resume.md` and `references/progress-rules.md`, which replace `routing.md`.
- Rewrite `skills/sdd-init/`. It has a SKILL.md plus `references/steps.md`, and `templates/` holding `foundation.md`, `tech-stack.md`, `test-strategy.md`, `conventions.md`, `team-practices.md`, `integrations.md`, `MEMORY.md`, `claude-md.md` and `git-convention.md`. Delete `reference.md`.
- Rewrite `skills/sdd-integrations/SKILL.md`.

**Interfaces:**
- Consumes: the `sdd status`, `sdd new` and `sdd progress add` contracts, and the Load-Bearing Rules owned by these skills.
- Produces:
  - **`sdd-workflow` frontmatter:** `allowed-tools: Bash(sdd status)`. The body injects `` !`sdd status` ``.
  - **`sdd-workflow` Steps:**
    1. Resume only when `Next:` names a skill, announcing it in one plain sentence (AC-11.5).
    2. Otherwise classify and pick brainstorm or specify with no user routing (AC-11.2).
  - **`sdd-workflow` `references/progress-rules.md`:** the single statement of the progress rules, with its `### Progress lines`.
  - **`sdd-init`:** writes only the template files, creates `MEMORY.md`, adds `.sdd/` to `.gitignore`, and never writes `settings.json`. The legacy and contradictory checks are removed.

**Test cases:** `test_structure.sh` "sdd-init templates present, no settings.json", "workflow injects status with allowed-tools", "test-strategy steering template has coverage keys", "no skill tells the user to run sdd", "every Progress lines template valid", and "each owner's Gates names its hard-gate keyword". `bin/sdd lint skills` must be clean for these 3 skills.
**Implements:** FR-1, FR-2, FR-6 | **Satisfies:** AC-2.4, AC-2.5, AC-3.5, AC-11.1, AC-11.2, AC-11.5, AC-11.6 (part)
**Depends on:** T1, T2, T5
**Wave:** 2

### Task T9: Brainstorm and specify (absorbing spec-update)

**Files:**
- Rewrite `skills/sdd-brainstorm/`: SKILL.md, `references/process.md`, `references/visual-mockups.md`, `references/prd-reviewer.md` (inline template with `model: sonnet`), and `templates/prd.md` and `templates/adr.md`.
  - Delete `reference.md`, `visual-companion.md`, `scripts/` and `spec-document-reviewer-prompt.md`.
- Rewrite `skills/sdd-specify/`: SKILL.md, `references/create.md`, `references/change.md` (PATCH/MINOR/MAJOR, the markers, the spec Ruling), `references/challenger.md`, and `templates/spec.md` (with the `**Type:**` header line) and `templates/mini-spec.md`.
  - Delete `reference.md`.
- Delete `skills/sdd-spec-update/`.

**Interfaces:**
- Consumes: `sdd new`, `sdd steering` and `sdd progress add`, the `spec-challenger` agent, and the Load-Bearing Rules owned by these skills.
- Produces:
  - Both skills create a spec with `sdd new` as their first creating step.
  - Approval is asked as one chat question with options.

**Test cases:** `test_structure.sh` "brainstorm and specify call sdd new", "visual-mockups reference exists", "test-pressure and visual companion files absent" (brainstorm part), "PRD reviewer template names model: sonnet", "removed skill names absent" (spec-update), "every Progress lines template valid", and "each owner's Gates names its hard-gate keyword". `bin/sdd lint skills` must be clean for both.
**Implements:** FR-1, FR-2, FR-6 | **Satisfies:** AC-2.3, AC-4.5, AC-9.4, AC-11.6 (part)
**Depends on:** T1, T2, T3, T5
**Wave:** 2

### Task T10: Plan and execute (absorbing subagent-driven-development and the worktree/commit parts of using-git)

**Files:**
- Rewrite `skills/sdd-plan/`: SKILL.md, `references/process.md`, `templates/plan.md`. Delete `reference.md` and `template.md`.
- Rewrite `skills/sdd-execute/`: SKILL.md, `references/parallel.md` (wave check, worktrees, integration, conflict scan), `references/native.md`, `references/dispatch.md` (the dispatch shape, status handling, escalation), `references/git.md` (commit convention, never `git add -A`, worktree setup). Delete `reference.md`.
- Delete `skills/subagent-driven-development/`.

**Interfaces:**
- Consumes: `sdd brief`, `sdd lint plan` and `sdd progress add`, the `implementer` agent from T6, and the Load-Bearing Rules owned by these skills.
- Produces:
  - **`sdd-plan`:**
    1. Saves `plan.md` with no approval wait.
    2. Runs `sdd lint plan`.
    3. Posts a summary of ≤10 lines.
    4. Records the mode as `Ruling:`.
    5. Continues to `sdd-execute` (AC-11.4).
  - **`sdd-execute`:**
    - Escalates to opus after the second failure.
    - Writes `execute — complete` only after verification.
    - Ends with the "Rulings I made" list.

**Test cases:** `test_structure.sh` "dispatch shape only in sdd-execute/references/dispatch.md", "plan skill has no approval wait and posts a ≤10-line summary", "removed skill names absent" (subagent-driven-development), "every Progress lines template valid", "each owner's Gates names its hard-gate keyword", and "no Gates keyword restated outside its owner". `bin/sdd lint skills` must be clean for both.
**Implements:** FR-1, FR-4, FR-6 | **Satisfies:** AC-6.4, AC-11.3 (part), AC-11.4
**Depends on:** T1, T3, T5, T6
**Wave:** 2

### Task T11: Review and finishing (absorbing receiving-code-review and the merge/cleanup parts of using-git)

**Files:**
- Rewrite `skills/sdd-review/`: SKILL.md, `references/review.md`, `references/fix-pass.md` (verify findings, spec over YAGNI, clarify first, one pass, RED→GREEN, a 3-field Ruling, `Finding:` for minors), `templates/evidence.md` (starts at FAIL, no `Final:`). Delete `reference.md` and `evidence-template.md`.
- Rewrite `skills/finishing-a-development-branch/`: SKILL.md, `references/options.md` (3 options, typed `discard`, worktree cleanup never forced, base branch detection). Delete `reference.md`.
- Delete `skills/receiving-code-review/` and `skills/using-git/`.

**Interfaces:**
- Consumes: `sdd review-package`, `sdd evidence-check --ref` and `sdd progress add`, the `code-reviewer` agent from T6, and the Load-Bearing Rules owned by these skills.
- Produces:
  - **Finishing** commits the finish line, then runs `sdd evidence-check <dir> --ref HEAD` before the merge or PR.
  - **User stops** happen only at evidence sign-off and the integration choice (AC-11.3).

**Test cases:** `test_structure.sh` "evidence template sections and starts FAIL", "removed skill names absent" (receiving-code-review, using-git), "every Progress lines template valid", "each owner's Gates names its hard-gate keyword", and "no Gates keyword restated outside its owner". `bin/sdd lint skills` must be clean for both.
**Implements:** FR-1, FR-2, FR-6 | **Satisfies:** AC-7.5, AC-7.7 (skill side), AC-11.3 (part), AC-11.6 (part)
**Depends on:** T1, T4, T5, T6
**Wave:** 2

### Task T12: Session-wrap and the discipline skills

**Files:**
- Rewrite `skills/session-wrap/`: SKILL.md, `references/modes.md` (quick and deep, the Handoff group with its `### Progress lines`), `templates/lesson.md`. Delete `reference.md` and `lesson.md`.
- Rewrite `skills/test-driven-development/`: SKILL.md, `references/rationalizations.md`, `references/writing-good-tests.md` (≤800 words).
- Rewrite `skills/systematic-debugging/`: SKILL.md, `references/` (root-cause-tracing, defense-in-depth and condition-based-waiting, each ≤800 words), keeping `find-polluter.sh` and `condition-based-waiting-example.ts`. Delete `test-pressure-1.md`, `test-pressure-2.md`, `test-pressure-3.md` and `test-academic.md`.
- Rewrite `skills/verification-before-completion/`: SKILL.md, `references/common-failures.md`. Delete `reference.md`.

**Interfaces:**
- Consumes: `sdd progress add`, and the Load-Bearing Rules owned by these skills.
- Produces: each discipline SKILL.md has an Iron Law, numbered core steps and a `Red flags` list, ≤300 words.

**Test cases:** `test_structure.sh` "discipline skills have Iron Law, numbered steps, Red flags", "test-pressure and visual companion files absent", "find-polluter.sh and condition-based-waiting-example.ts present and linked", "skill model pins unchanged", "every Progress lines template valid", and "each owner's Gates names its hard-gate keyword". `bin/sdd lint skills` must be clean for these 4 skills.
**Implements:** FR-1, FR-2 | **Satisfies:** AC-2.1, AC-2.2
**Depends on:** T1, T5
**Wave:** 2

### Task T13: writing-skills goes repo-local, and the skill-writing rule

**Files:**
- Move `skills/writing-skills/` → `.claude/skills/writing-skills/` with `git mv`, then trim it to the lean shape. Its large references may stay as references under `.claude/skills/`, since `.claude/skills/` is not shipped.
- Rewrite `.claude/rules/skill-writing.md` for the Steps/Gates/References shape and its word limits.

**Interfaces:**
- Consumes: the FR-1 rules.
- Produces: no shipped interface.

**Test cases:** `test_structure.sh` "writing-skills is repo-local only", "exactly 13 skill dirs", and "removed skill names absent" (writing-skills).
**Implements:** FR-2 | **Satisfies:** AC-1.6, AC-10.10 (rule part)
**Depends on:** T5
**Wave:** 2

### Task T14: Docs, manifests, changelog, gitignore

**Files:** Modify `README.md`, `CLAUDE.md`, `docs/contributing.md`, `CHANGELOG.md`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` and `.gitignore`.
**Interfaces:**
- Consumes: the spec's breaking-change list.
- Produces:
  - **Manifests:** version `6.0.0`.
  - **CHANGELOG:** a `## [6.0.0]` section with a `### BREAKING` list.
  - **README:** a Requirements section (the minimum Claude Code version with plugin `bin/` on PATH) and a chat-flow usage walkthrough. It has no `sdd` command list.
  - **`docs/contributing.md`:** documents the 8 subcommands as agent-facing, plus `scripts/lib/` and `tests/cli/`.
  - **`CLAUDE.md`:** the Architecture section updated.
  - **`.gitignore`:** a `.sdd/` line.

**Test cases:** `test_structure.sh` "versions equal and 6.0.0", "CHANGELOG 6.0.0 BREAKING items", "README Requirements has min version, no sdd command list in usage", "contributing documents the 8 subcommands", ".gitignore has .sdd/", and "removed skill names absent" (README and contributing). `jq .` passes on both manifests.
**Implements:** FR-6, FR-7 | **Satisfies:** AC-6.6, AC-10.7, AC-10.8, AC-10.9, AC-10.10, AC-11.7
**Depends on:** Wave 0
**Wave:** 2

## Wave 3: Integration Verification

**Implements:** All FRs | **Satisfies:** All ACs.

- AC-1.1, AC-1.2, AC-1.3, AC-1.5, AC-5.6 and AC-8.2 are met jointly by T8–T13. AC-5.7 is met by the dogfood step below. AC-10.3–AC-10.6 are met by T0.
- AC-1.7, AC-2.5, AC-11.2, AC-11.3, AC-11.5 and AC-11.6 are verified at review.
**Depends on:** All earlier waves
**Wave:** 3

1. Run the suite command from Global Constraints, plus `jq .` and shellcheck when available. Everything must pass with 0 failed files.
2. Run `bin/sdd lint skills`, and confirm the total SKILL.md words are ≤4000 from `test_structure.sh` output.
3. Dogfood:
   - `bin/sdd lint progress docs/specs/032-lean-plugin-rewrite/progress.md` exits 0.
   - From T1's integration onward, every new progress line in this feature is written with `bin/sdd progress add`.
4. Manual resume check: `bin/sdd status` on this branch prints `Spec: docs/specs/032-lean-plugin-rewrite` with the current Phase and `Next:`. `session-start.sh` output still has its progress section.
5. Load-Bearing Rules walk: for each table row, name the owning file and line. This is review input for AC-1.7.
6. Hand off to `sdd-superpowers:sdd-review`. From this point it is the new lean skill.

## Pre-Implementation Gates

- **Simplicity:** three components (one CLI over shared libs, hooks, skill prose). No new dependency.
- **Anti-abstraction:** one dispatcher, and one implementation per rule shared by the CLI and the hooks. `review-package` moves as-is.
- **Integration-first:** every library signature, the dispatcher and every test is committed in Wave 0, before any implementation.
- **Complexity note on T7:** it is the only Wave 2 task that changes executable hooks. It touches 8 files at once because all 8 change their `source` paths and share libraries. It could be split by file, but the files are tiny and are verified together by the existing hook suite.

## Execution Recommendation

**Parallel.**

- Wave 1 has 6 independent tasks with disjoint files.
- Wave 2 has 8, most of them skill rewrites that each need only their own brief plus the spec's Load-Bearing Rules table.
