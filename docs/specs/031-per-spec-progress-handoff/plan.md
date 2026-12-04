# Implementation Plan: Per-Spec Progress Log and Session Handoff

**Goal:** Replace the execute-only `ledger.md` with a lifecycle-wide, append-only `docs/specs/NNN/progress.md`. Hooks load it on session and subagent start, `sdd-workflow` resumes from it, and `session-wrap` writes approved handoffs.
**Spec:** docs/specs/031-per-spec-progress-handoff/spec.md
**Decisions:** docs/adr/031-per-spec-progress-log.md
**Created:** 2026-12-04

## Context

Long-running features lose their state across sessions and compactions. The 030 ledger covers only execute and review, and nothing loads it. This plan delivers the 7 stories of spec 031 in 1 contract wave and 3 parallel waves.

The plan is executed by the *current* (030) `sdd-execute`, which still says "ledger.md". **Ruling (FR-7 bootstrap):** the controller writes every execution event to `docs/specs/031-per-spec-progress-handoff/progress.md` using the 031 grammar, never to a `ledger.md`. *Cost if wrong:* none, since the file already exists and is in the 031 format.

## Global Constraints

- **SKILL.md files** follow `.claude/rules/skill-writing.md`:
  - every touched `SKILL.md` stays ≤500 words;
  - new write instructions go in a `### Progress lines` subsection of the skill's `reference.md` (FR-5);
  - each `SKILL.md` gets at most a one-line pointer.
- **Bash** follows `.claude/rules/bash-scripting.md`:
  - `#!/usr/bin/env bash` and `set -euo pipefail`;
  - variables quoted as `"${var}"`;
  - `[[ ]]` conditionals and `local` variables;
  - no `eval`, no parsing of `ls` output.
- **Hooks** follow `.claude/rules/hook-scripts.md`:
  - `INPUT=$(cat)` at the top;
  - `detect_sdd_project "$CWD" || exit 0` first;
  - shared logic lives in `scripts/hooks/lib/`;
  - each hook finishes in under 5s;
  - no writes from hooks.
- **Tests** follow `.claude/rules/test-scripts.md`:
  - source `helpers.sh` first;
  - every assertion has a label;
  - fixtures live in `tests/hooks/fixtures/`;
  - temp dirs are removed by `trap`;
  - every file ends with `summarize`;
  - every suite has a negative path.
- **Log content is data.** Hooks pass it to `jq` only via `--arg` and never execute or `eval` it.
- **Hook output is always valid JSON.** A missing, empty, or malformed `progress.md` never makes a hook exit non-zero.
- **Line grammar** is the spec's Design and Contracts table, verbatim. The separator is ` — ` (space, U+2014, space).
- **`progress.md` is written only by the controller.** Implementers never write it.
- **Suite command:** `bash tests/hooks/run_all.sh && bash tests/016-verify-skill-structure.sh`. The expected result is `=== TOTAL: N files passed, 0 files failed ===` and 016 all pass. In addition, `jq .` passes on `hooks/hooks.json`, `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`.

## Review Focus

1. **Stale handoff ordering.** A `Handoff:` line that comes before the last `Phase:` line must be shown as stale. Getting this wrong silently feeds an outdated next action into every resume. Pinned in T0: `test_progress_lib.sh` case "handoff before last phase is stale".
2. **The 2000-char budget must keep phase and handoff whole.** Truncation drops the oldest tail lines and never splits a line or a multi-byte em dash. If it did, the next action could be lost or the JSON could become invalid. Pinned in T0: `test_progress_lib.sh` case "section budget keeps phase and handoff, drops oldest tail".
3. **Degenerate logs.** A missing file, an identity-only file, and a file with CRLF line endings must each produce valid JSON and `Phase: none` / `Handoff: none`. Pinned in T0: `test_session_start.sh` case "identity-only progress yields none lines and valid JSON".
4. **Finished detection uses the *last* `Phase:` line, not "contains finish".** A spec that was reopened after finishing must resume, and a finished spec must not. Pinned in T0: `test_progress_lib.sh` case "reopened after finish is not finished".
5. **The grammar check must actually reject bad lines.** It must not pass vacuously. Pinned in T0: `test_progress_contracts.sh` case "grammar check rejects bad fixture line".

## Wave 0: Contracts and Stubs

### Task T0: Library stub, fixtures, and failing contract tests

**Implements:** FR-1, FR-2, FR-3 (contract), all ACs as tests | **Satisfies:** test side of AC-1.x through AC-7.x

**Files:**
- Create: `scripts/hooks/lib/progress.sh` (stub below)
- Create: `tests/hooks/test_progress_lib.sh`
- Create: `tests/hooks/test_progress_contracts.sh`
- Create fixtures under `tests/hooks/fixtures/`. Each body is a `progress.md`:
  - `progress_normal.md`: phases with a fresh handoff;
  - `progress_stale_handoff.md`;
  - `progress_finished.md`;
  - `progress_reopened.md`: finish, then `Phase: execute — started`;
  - `progress_identity_only.md`;
  - `progress_long_tail.md`: ≥15 lines of about 400 chars with em dashes;
  - `progress_crlf.md`;
  - `progress_bad_line.md`: one line with prefix `Final:`;
  - `progress_2000_lines.md`: may be generated in the test with a `for` loop instead of committed.
- Modify: `tests/hooks/test_session_start.sh`, `tests/hooks/test_subagent_start.sh`, `tests/hooks/test_stop.sh`, `tests/hooks/test_review_package.sh`, `tests/hooks/test_pipeline_contracts.sh`. Add or replace cases only; existing passing cases stay.

**Interfaces:**
- Consumes: nothing.
- Produces: the `scripts/hooks/lib/progress.sh` function signatures (stub below), each documented in a header comment. Also the test case names below, which later tasks must turn green.

**Test cases:**

`test_progress_lib.sh` (sources the lib, uses fixtures):
- "progress_file prints path when present / empty when absent"
- "last phase is last Phase: line"
- "no Phase line → empty"
- "fresh handoff printed verbatim"
- "handoff before last phase is stale": the output starts with `Handoff: stale — `
- "no handoff → empty"
- "finished when last phase is finish complete" (exit 0)
- "reopened after finish is not finished" (exit 1)
- "identity-only not finished" (exit 1)
- "tail returns last n lines"
- "section has Phase: none / Handoff: none for identity-only"
- "section budget keeps phase and handoff, drops oldest tail": with `progress_long_tail.md` and a 2000 budget, the length is ≤2000, both lines are present, and the newest tail line is present
- "section never splits a multibyte char": the output passes `iconv -f UTF-8 -t UTF-8`
- "CRLF lines parsed": the phase is read without `\r`
- "missing file: every function exits 0 with empty output" (negative path)
- "2000-line file under 1s"

`test_session_start.sh` (new cases):
- "progress section present with phase and handoff" (AC-4.1)
- "section order foundation, progress, MEMORY, spec" (AC-4.3)
- "no progress.md → no progress section, other sections unchanged" (AC-4.4)
- "stale handoff rendered stale" (AC-4.5)
- "identity-only progress yields none lines and valid JSON"
- "2000-line progress under 5s"

`test_subagent_start.sh` (new cases):
- "spec and progress → title, objective, then phase and handoff" (AC-5.1)
- "progress without spec.md → phase and handoff emitted" (AC-5.2)
- "no spec, identity-only progress → no output" (AC-5.3)
- "no spec, no progress → no output" (AC-5.3)

`test_stop.sh` (new cases):
- "writes + unfinished progress → message contains `append a Handoff via session-wrap`" (AC-7.1)
- "writes + no progress → message unchanged" (AC-7.2)
- "writes + finished progress → message unchanged" (AC-7.2)
- "stop hook modifies nothing under docs/specs" (AC-7.3): compare `find docs/specs -newer` against a marker file

`test_review_package.sh`:
- rename every `ledger.md` fixture write to `progress.md`, with the identity `# SDD progress — spec: …/`
- "progress rulings listed in ## Rulings" (AC-2.4)
- "progress.md excluded from ## Diff and --stat" (AC-2.4)

`test_pipeline_contracts.sh`:
- replace line 42 (`ledger\.md`) with `progress\.md`
- replace line 69 (`# SDD ledger — spec:`) with "I1: execute creates progress with directory identity", grepping `# SDD progress — spec: docs/specs/` in `skills/sdd-execute/reference.md` (AC-1.2)

`test_progress_contracts.sh` (structural):
- "rename: no whole-word `ledger` in skills/ agents/ scripts/ hooks/ tests/ README.md docs/contributing.md": `grep -rniw ledger`, excluding this file (AC-2.1)
- "030 progress.md exists, ledger.md absent" (AC-2.2)
- "030 progress.md ends with finish line, first line is legacy" (AC-2.3)
- "versions are 5.0.0 in plugin.json and marketplace.json" (AC-2.5)
- "CHANGELOG has 5.0.0 breaking rename entry" (AC-2.5)
- "writer <skill> reference.md has ### Progress lines", for each of `sdd-brainstorm sdd-specify sdd-plan sdd-execute sdd-review receiving-code-review finishing-a-development-branch sdd-spec-update session-wrap` (FR-5)
- "writer templates match grammar" (AC-1.3): extract the backticked strings starting with a prefix word from each `### Progress lines` subsection, then validate each with the grammar function below, where `<…>` placeholders count as fields
- "grammar check passes 031 progress.md" (AC-1.4)
- "grammar check rejects bad fixture line" (AC-1.4 negative)
- "brainstorm/specify create identity line" (AC-1.1): grep `# SDD progress — spec: docs/specs/NNN-slug/`
- "phase started/complete in each phase skill" (AC-3.1)
- "no duplicate started rule" (AC-3.2): grep `already .*started` in the shared rule location
- "re-entry writes started" (AC-3.3)
- "review complete with evidence" (AC-3.4)
- "finishing appends finish only on merge/PR" (AC-3.5)
- "spec-update Ruling form, no Phase line" (AC-3.6)
- "Fix:/Finding: replace Final: lines" (AC-3.7): lacks `Final: fixed` and `Final: minor` in `sdd-review/reference.md`
- "BLOCKED line on BLOCKED/NEEDS_CONTEXT" (AC-3.8)
- "implementer never writes progress.md" (AC-3.9): grep in `agents/implementer.md`
- "workflow resume announcement and Resume Table" (AC-4.6/4.7): grep `Resuming spec` and the table rows in `skills/sdd-workflow/routing.md`
- "session-wrap Handoff group, finished suppression, this-session rule, summary words" (AC-6.1, 6.2, 6.5, 6.6)
- "session-wrap SKILL.md ≤500 words" (AC-6.7): `wc -w`

The grammar validator is a test-local function in `test_progress_contracts.sh`, `valid_progress_line <line>`. It checks the eight prefixes and their bodies with `[[ =~ ]]` patterns, the date as `[0-9]{4}-[0-9]{2}-[0-9]{2}`, and the enums from the spec table. It is not production code.

**Depends on:** nothing
**Wave:** 0

```bash
#!/usr/bin/env bash
# scripts/hooks/lib/progress.sh — source this file; do not execute.
# Reads docs/specs/NNN-slug/progress.md (spec 031). Content is data: never eval'd.
#   progress_file <spec_dir>             prints <spec_dir>/progress.md if it exists; exit 0
#   progress_last_phase <file>           prints last "Phase:" line (CR stripped) or nothing; exit 0
#   progress_last_handoff <file>         prints last "Handoff:" line, prefixed "Handoff: stale — "
#                                        when it precedes the last "Phase:" line; or nothing; exit 0
#   progress_is_finished <file>          exit 0 iff last Phase: line is "Phase: finish — complete…"
#   progress_tail <file> <n>             prints last n lines (CR stripped); exit 0
#   progress_section <file> <max_chars>  prints the phase line (or "Phase: none"), the handoff line
#                                        (or "Handoff: none"), then as many newest tail-15 lines as
#                                        fit in max_chars (whole lines only); exit 0

progress_file()          { return 0; }
progress_last_phase()    { return 0; }
progress_last_handoff()  { return 0; }
progress_is_finished()   { return 1; }
progress_tail()          { return 0; }
progress_section()       { return 0; }
```

Run the suite and confirm the new cases FAIL while every pre-existing case still passes. Commit: `test(031): add progress log contract tests and lib stub`.

## Wave 1: Library, rename, and skill prose

Six tasks, file-disjoint, all consuming only the Wave 0 contracts.

### Task T1: Implement the progress library

**Files:**
- Modify: `scripts/hooks/lib/progress.sh`

**Interfaces:**
- Consumes: the T0 stub signatures.
- Produces: working implementations of the same six functions, with the same signatures.

**Test cases:** every `test_progress_lib.sh` case from T0 turns green. These include "handoff before last phase is stale", "section budget keeps phase and handoff, drops oldest tail", "section never splits a multibyte char", "reopened after finish is not finished", "CRLF lines parsed", "missing file: every function exits 0 with empty output", and "2000-line file under 1s".

**Implements:** FR-2, FR-3 | **Satisfies:** AC-4.2, AC-4.5 (library side)
**Depends on:** Wave 0
**Wave:** 1

### Task T2: Rename in review-package and move 030's log

**Files:**
- Modify: `scripts/review-package.sh`. It reads `Ruling:` lines from `progress.md` and excludes `:(top,exclude)<spec_dir>/progress.md`; the comments are reworded.
- Move: `docs/specs/030-lean-parallel-evidence-pipeline/ledger.md` → `progress.md` with `git mv`, then append exactly `Phase: finish — complete — 2026-12-04`.

**Interfaces:**
- Consumes: nothing new.
- Produces: `review-package.sh` with its CLI unchanged.

**Test cases:**
- `test_review_package.sh`: "progress rulings listed in ## Rulings"
- `test_review_package.sh`: "progress.md excluded from ## Diff and --stat"
- `test_progress_contracts.sh`: "030 progress.md exists, ledger.md absent"
- `test_progress_contracts.sh`: "030 progress.md ends with finish line, first line is legacy"

**Implements:** FR-4 | **Satisfies:** AC-2.2, AC-2.3, AC-2.4
**Depends on:** Wave 0
**Wave:** 1

### Task T3: Execute-side skills and implementer agent

**Files:**
- Modify: `skills/sdd-execute/SKILL.md`, `skills/sdd-execute/reference.md`
- Modify: `skills/subagent-driven-development/SKILL.md`, `skills/subagent-driven-development/reference.md`
- Modify: `agents/implementer.md`

**Interfaces:**
- Consumes: the spec's line grammar.
- Produces: a `### Progress lines` subsection in `sdd-execute/reference.md` with these templates:
  - `Phase: execute — started — <date>`
  - `Phase: execute — complete — <date>`
  - `Wave <n>: <check|complete> — <detail>`
  - `Task <task-id>: complete — commits <sha>..<sha> — tests: <result>`
  - `Ruling: <decision> — <why> — <cost if wrong>`
  - `BLOCKED: <task-id> — <cause> — <action taken>`
  - `Finding: <summary> — <deferred|noted>`

  It also contains three rules:
  - creating the file with `# SDD progress — spec: docs/specs/NNN-slug/` when it is absent, on both the plan path and the bounded path;
  - the no-duplicate-`started` rule;
  - only the controller writes the file.

  `agents/implementer.md` gains "Never write docs/specs/*/progress.md".

**Test cases:**
- `test_pipeline_contracts.sh`: "AC-5.1: progress file" and "I1: execute creates progress with directory identity"
- `test_progress_contracts.sh`:
  - "writer sdd-execute reference.md has ### Progress lines"
  - "writer templates match grammar"
  - "BLOCKED line on BLOCKED/NEEDS_CONTEXT"
  - "implementer never writes progress.md"
  - "no duplicate started rule"
- `test_progress_contracts.sh`: the rename grep, with no `ledger` left in these files

**Implements:** FR-1, FR-4, FR-5 | **Satisfies:** AC-1.2, AC-3.1 (execute), AC-3.2, AC-3.8, AC-3.9
**Depends on:** Wave 0
**Wave:** 1

### Task T4: Review and finish skills

**Files:**
- Modify: `skills/sdd-review/SKILL.md`, `skills/sdd-review/reference.md`
- Modify: `skills/receiving-code-review/reference.md`
- Modify: `skills/finishing-a-development-branch/SKILL.md`, `skills/finishing-a-development-branch/reference.md`

**Interfaces:**
- Consumes: the spec's line grammar.
- Produces: a `### Progress lines` subsection in each of the three `reference.md` files:
  - **sdd-review:**
    - `Phase: review — started — <date>`
    - `Phase: review — complete — <date> — evidence <PASS|FAIL>`
    - `Fix: <finding-id> — <what> — <test result>`
    - `Finding: <summary> — deferred`

    These replace the `Final: fixed …` and `Final: minor (deferred): …` lines.
  - **receiving-code-review:** `Fix:` and `Finding:`.
  - **finishing:** `Phase: finish — complete — <date>`, appended and committed on the feature branch before a local merge or PR creation. Nothing is appended on keep or discard.

**Test cases:**
- `test_progress_contracts.sh`:
  - "review complete with evidence"
  - "Fix:/Finding: replace Final: lines"
  - "finishing appends finish only on merge/PR"
  - "writer templates match grammar" for these three
  - the rename grep
- Suite 016: the touched SKILL.md files still pass.

**Implements:** FR-1, FR-4, FR-5 | **Satisfies:** AC-3.1 (review), AC-3.4, AC-3.5, AC-3.7
**Depends on:** Wave 0
**Wave:** 1

### Task T5: Front-end skills and resume routing

**Files:**
- Modify: `skills/sdd-brainstorm/reference.md`
- Modify: `skills/sdd-specify/reference.md`
- Modify: `skills/sdd-plan/reference.md`
- Modify: `skills/sdd-spec-update/reference.md`
- Modify: `skills/sdd-workflow/SKILL.md` (one-line pointer only), `skills/sdd-workflow/routing.md`

**Interfaces:**
- Consumes: the spec's line grammar and Resume Table.
- Produces:
  - **`### Progress lines` in brainstorm, specify, and plan:**
    - `Phase: <phase> — started — <date>`
    - `Phase: <phase> — complete — <date>` on user approval
    - brainstorm and specify also get the create-with-identity rule
    - the no-duplicate-`started` and re-entry rules, stated once in `sdd-workflow/routing.md` and referenced from each
  - **sdd-spec-update:** `Ruling: spec <PATCH|MINOR|MAJOR> v<X.Y.Z>: <change> — <why> — <cost if wrong>`, with no `Phase:` line.
  - **routing.md:** a "Resume from progress" section with:
    - the AC-4.6/4.7 conditions;
    - the announcement `Resuming spec NNN at phase <X>; next: <Y>`;
    - the Resume Table, verbatim from the spec;
    - "propose, don't invoke; skip classification".

**Test cases:**
- `test_progress_contracts.sh`:
  - "brainstorm/specify create identity line"
  - "phase started/complete in each phase skill"
  - "re-entry writes started"
  - "spec-update Ruling form, no Phase line"
  - "workflow resume announcement and Resume Table"
  - "writer templates match grammar" for these four
  - the rename grep for `sdd-spec-update/reference.md`
- Suite 016 passes for `sdd-workflow`.

**Implements:** FR-1, FR-2, FR-5 | **Satisfies:** AC-1.1, AC-3.1 (brainstorm/specify/plan), AC-3.2, AC-3.3, AC-3.6, AC-4.6, AC-4.7
**Depends on:** Wave 0
**Wave:** 1

### Task T6: Session-wrap handoff

**Files:**
- Modify: `skills/session-wrap/SKILL.md` (trim to ≤500 words)
- Create: `skills/session-wrap/reference.md`

**Interfaces:**
- Consumes: the `Handoff:` grammar and `progress_is_finished` semantics: the last `Phase:` line is `finish — complete`.
- Produces:
  - **The Handoff group** in both modes:

    ```markdown
    **Handoff:**
    - [handoff] Handoff: <phase|none> — done: <…> — next: <…> — open: <…|none>
    ```

  - **Rules:**
    - suppress the group when the spec is finished;
    - Skip, or Select without the handoff, means no write;
    - Save all, or Select with the handoff, appends exactly that line;
    - `Ruling:`/`BLOCKED:`/`Fix:`/`Finding:` lines from `git diff HEAD -- <progress.md>` plus this session's commits count as candidate sources;
    - the closing summary says `handoff written` or `handoff skipped`.
  - **`### Progress lines`:** the `Handoff:` template.
  - Detail moved out of `SKILL.md` (Deep Mode tables, error handling detail) goes into `reference.md`; nothing is deleted.

**Test cases:**
- `test_progress_contracts.sh`:
  - "session-wrap Handoff group, finished suppression, this-session rule, summary words"
  - "session-wrap SKILL.md ≤500 words"
  - "writer session-wrap reference.md has ### Progress lines"
- Suite 016 still passes for `session-wrap`.

**Implements:** FR-5 | **Satisfies:** AC-6.1–AC-6.7
**Depends on:** Wave 0
**Wave:** 1

## Wave 2: Hooks, docs, and release

Four tasks, file-disjoint, consuming T1's library from Wave 1.

### Task T7: SessionStart progress section

**Files:**
- Modify: `scripts/hooks/session-start.sh`

**Interfaces:**
- Consumes: `progress_file`, `progress_section <file> 2000` (T1), and `detect_active_spec` (`scripts/hooks/lib/detect-active-spec.sh`).
- Produces: the section `=== Active spec progress: <dir>/progress.md ===`. Section order: foundation → progress → MEMORY → spec head. The 8000-char cap is unchanged.

**Test cases:** the T0 `test_session_start.sh` cases:
- "progress section present with phase and handoff"
- "section order foundation, progress, MEMORY, spec"
- "no progress.md → no progress section, other sections unchanged"
- "stale handoff rendered stale"
- "identity-only progress yields none lines and valid JSON"
- "2000-line progress under 5s"

**Implements:** FR-3 | **Satisfies:** AC-4.1–AC-4.5
**Depends on:** T1
**Wave:** 2

### Task T8: SubagentStart progress lines

**Files:**
- Modify: `scripts/hooks/subagent-start.sh`

**Interfaces:**
- Consumes: `progress_file`, `progress_last_phase`, `progress_last_handoff` (T1).
- Produces:
  - the existing output followed by `Phase: …` and `Handoff: …` lines, rendered `none` when absent;
  - when there is no `spec.md`: emits only if the phase or handoff is non-empty.

**Test cases:** the T0 `test_subagent_start.sh` cases (AC-5.1–5.3), all four.

**Implements:** FR-3 | **Satisfies:** AC-5.1, AC-5.2, AC-5.3
**Depends on:** T1
**Wave:** 2

### Task T9: Stop hook handoff reminder

**Files:**
- Modify: `scripts/hooks/stop.sh`

**Interfaces:**
- Consumes: `progress_file`, `progress_is_finished` (T1).
- Produces: the existing `systemMessage`, plus the sentence `If work on the active spec continues next session, append a Handoff via session-wrap.` It is added only when files were written, `progress.md` exists, and the spec is not finished.

**Test cases:** the T0 `test_stop.sh` cases:
- "writes + unfinished progress → message contains `append a Handoff via session-wrap`"
- "writes + no progress → message unchanged"
- "writes + finished progress → message unchanged"
- "stop hook modifies nothing under docs/specs"

**Implements:** FR-3 | **Satisfies:** AC-7.1, AC-7.2, AC-7.3
**Depends on:** T1
**Wave:** 2

### Task T10: Docs, manifests, and changelog

**Files:**
- Modify: `README.md`, `docs/contributing.md`, `CLAUDE.md` (Architecture: the progress log and the SessionStart/SubagentStart progress injection)
- Modify: `CHANGELOG.md`, `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`

**Interfaces:**
- Consumes: nothing.
- Produces: version `5.0.0` in both manifests. `CHANGELOG.md` gets a `## [5.0.0]` entry whose "Breaking" item names `ledger.md` → `progress.md` with no fallback.

**Test cases:**
- `test_progress_contracts.sh`:
  - "versions are 5.0.0 in plugin.json and marketplace.json"
  - "CHANGELOG has 5.0.0 breaking rename entry"
  - the rename grep for `README.md` and `docs/contributing.md`
- `jq .` passes on both manifests.

**Implements:** FR-4 | **Satisfies:** AC-2.1, AC-2.5
**Depends on:** Wave 0
**Wave:** 2

## Wave 3: Integration Verification

**Implements:** All FRs | **Satisfies:** All ACs
**Depends on:** All earlier waves
**Wave:** 3

- Run the suite command from Global Constraints, and `jq .` on the three JSON configs. All pass, with 0 failed files.
- Run `shellcheck --severity=warning` on `scripts/hooks/lib/progress.sh`, `session-start.sh`, `subagent-start.sh`, `stop.sh`, and `scripts/review-package.sh`, if shellcheck is installed.
- Dogfood check: confirm every line of 031's `progress.md` passes "grammar check passes 031 progress.md". It now includes every execution event written during this plan.
- Manual resume check: run `session-start.sh` with a payload whose `cwd` is this repo on branch `031-…` and confirm the progress section shows `Phase: execute …` and the last handoff.
- Check every AC against evidence, then hand off to `sdd-superpowers:sdd-review`.
- Commit: `feat(031): per-spec progress log and session handoff`.

## Pre-Implementation Gates

- **Simplicity.** Three components: one library, three hooks, and skill prose. No new dependency; only `grep`, `tail`, `awk` and `jq`, which are already used.
- **Anti-abstraction.** One rendering function (`progress_section`) is shared, so SessionStart is not the only place the budget logic lives. SubagentStart calls the primitives directly.
- **Integration-first.** The library signatures and every AC test are committed in Wave 0 before any implementation.
- **Complexity note.** `progress_section` is a sixth function beyond FR-3's five. The spec says "must provide" without excluding others. It exists so that the budget and truncation rule (Review Focus #2) is unit-testable apart from the hook.

## Execution Recommendation

**Parallel.** Wave 1 has six file-disjoint tasks, most of them skill-prose edits. Each needs only its own task text plus the spec grammar. Wave 2 runs four more in parallel.
