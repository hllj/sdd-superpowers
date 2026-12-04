# PRD: Per-Spec Progress Log and Session Handoff

**Date:** 2026-12-04
**Feature:** 031-per-spec-progress-handoff

## Problem

Long-running SDD features span many sessions and context compactions. Today a fresh session cannot tell which phase a spec is in or what should happen next:

1. **The only durable progress record covers two phases.** `docs/specs/NNN/ledger.md` (feature 030) records execute and review events only. Brainstorm, specify, plan, and finish leave no trace there.
2. **Nothing loads it.** The `SessionStart` hook injects `foundation.md`, `MEMORY.md`, and the first 50 lines of `spec.md`. The `SubagentStart` hook injects only the spec title and objective, and skips specs that have no `spec.md` yet.
3. **Handoff is left to chance.** `session-wrap` captures memory and lessons but never records where the work stopped. The next session reconstructs state from `git log` and guesswork.
4. **Experience is not reused.** Rulings, blockers, fix rounds, and findings accumulate in one file per spec. No line grammar is stable enough for a later tool to mine them across specs.

The upstream superpowers plugin keeps a per-plan `progress.md` ledger as the controller's recovery map ("trust the ledger and `git log` over your own recollection"). This repository adopted that idea for execution only.

## Users & Context

**Primary users:** Claude:

- the main session, which resumes work after a new session or compaction;
- dispatched subagents, which start cold.

**Secondary users:** SDD practitioners. They read `progress.md` to see where a feature stands, and approve the handoff line at session end.

**Touches:**

- skills: `sdd-workflow`, `sdd-brainstorm`, `sdd-specify`, `sdd-spec-update`, `sdd-plan`, `sdd-execute`, `subagent-driven-development`, `sdd-review`, `receiving-code-review`, `finishing-a-development-branch`, `session-wrap`;
- hooks: `scripts/hooks/session-start.sh`, `subagent-start.sh`, `stop.sh`, and a new `scripts/hooks/lib/progress.sh`;
- `scripts/review-package.sh`, `tests/hooks/`, `README.md`, `docs/contributing.md`, plugin manifests.

## Goals

### Progress log file

- Every spec directory gets a committed, append-only `docs/specs/NNN-slug/progress.md`. It is created by the first phase skill that touches the spec: `sdd-brainstorm`, or `sdd-specify` (also for bounded mini-specs).
- The first line is the identity line `# SDD progress — spec: docs/specs/NNN-slug/`. The identity is the spec directory, because at brainstorm time `spec.md` does not exist yet.
- Every later line starts with exactly one of these prefixes:

| Prefix | Meaning | Example |
|--------|---------|---------|
| `Phase:` | Phase entered or completed | `Phase: execute — started — 2026-12-04` |
| `Task <id>:` | Task status (unchanged from 030) | `Task T3: complete (commits a1b2c3d..e4f5a6b, tests: 12/12)` |
| `Wave <n>:` | Wave check or completion | `Wave 1: complete — every test owned by Wave 1 green` |
| `Ruling:` | Decision with cost if wrong | `Ruling: <decision> — <why> — <cost if wrong>` |
| `BLOCKED:` | Blocker and its cause | `BLOCKED: T3 — worktree base wrong — re-dispatched` |
| `Fix:` | One review fix round | `Fix: I4 — contract test RED→GREEN (26aea52)` |
| `Finding:` | Surprise, or deferred minor | `Finding: Agent worktree starts from master` |
| `Handoff:` | End-of-session handoff | `Handoff: execute — done: T1–T5 — next: Wave 2 dispatch — open: none` |

- Phase values: `brainstorm`, `specify`, `plan`, `execute`, `review`, `finish`. Phase states: `started`, `complete`. No `paused` state: an unfinished phase is a `started` line followed by a `Handoff:`.
- The current status is derived, never stored: it is the last `Phase:` line plus the last `Handoff:` line.
- A `Handoff:` line that comes before the last `Phase:` line is **stale**. Readers report the next action as "unknown (handoff stale)".
- Only the controller session writes `progress.md`. Implementers and other subagents never write it.

### Rename from `ledger.md`

- `docs/specs/030-lean-parallel-evidence-pipeline/ledger.md` is moved with `git mv` to `progress.md`. Its content is kept verbatim.
- Every reference to the `ledger.md` artifact changes to `progress.md`. There is no read fallback for `ledger.md` (see ADR 031-per-spec-progress-log).
- One line, `Phase: finish — complete`, is appended to 030's `progress.md` so that readers do not treat 030 as unfinished. This is an append, not a rewrite.
- The identity line format changes as well as the file name. The old forms were `# SDD ledger — plan: <plan.md>` and `# SDD ledger — spec: <spec.md> (bounded)`. The new form is the directory identity for every path, plan or bounded. `tests/hooks/test_pipeline_contracts.sh` assertions on the ledger's first line change with it.

### Writers

| Skill | Writes |
|-------|--------|
| `sdd-brainstorm` / `sdd-specify` | Creates the file and identity line; `Phase: brainstorm\|specify — started`, then `— complete` on user approval |
| `sdd-spec-update` | `Ruling: spec <PATCH\|MINOR\|MAJOR> vX.Y.Z — <change> — <cost if wrong>` |
| `sdd-plan` | `Phase: plan — started`, then `— complete` on approval |
| `sdd-execute` | Creates the file with the directory identity line if it is absent (specs started before 031); `Phase: execute`, `Wave`, `Task`, `Ruling`, `BLOCKED`, `Finding` (same events as 030) |
| `sdd-review` / `receiving-code-review` | `Phase: review`, `Fix:`, `Finding:` for deferred minors, and the evidence result as a `Phase: review — complete — evidence <PASS\|FAIL>` line |
| `finishing-a-development-branch` | `Phase: finish — complete` |
| `session-wrap` | `Handoff:`, only when the user approves |

- **Word budgets.** Several writer skills are already at or near the 500-word limit: `session-wrap` 654, `receiving-code-review` 505, `sdd-execute` 500, `finishing-a-development-branch` 499, `sdd-specify` 496. New write steps go into each skill's `reference.md`. `session-wrap` has no `reference.md` yet, so this feature creates one and moves enough detail into it to bring `SKILL.md` to ≤500 words. Each `SKILL.md` gains at most a one-line pointer.

### Readers

1. **New hook library `scripts/hooks/lib/progress.sh`.** It provides `progress_file <spec_dir>`, `progress_last_phase <file>`, `progress_last_handoff <file>`, and `progress_tail <file> <n>`. It uses only `grep`, `tail`, and shell built-ins, and returns empty output (exit 0) when the file is missing.
2. **`SessionStart`** adds an "Active spec progress" section: the last `Phase:` line, the last `Handoff:` line, and the last 15 lines of `progress.md`. The section order becomes foundation → progress → MEMORY → spec head, so that a growing `MEMORY.md` is truncated by the 8000-character cap before the progress section is.
3. **`SubagentStart`** adds the last `Phase:` and `Handoff:` lines. It also runs when the active spec has `progress.md` but no `spec.md`.
4. **`sdd-workflow`.** When the active spec has `progress.md` with no `Phase: finish — complete` line, it announces "Resuming spec NNN at phase <X>; next: <Y>", where `<Y>` comes from the last `Handoff:` line, or "unknown" if there is none or it is stale. It then proposes invoking that phase's skill. The user decides.
5. **`sdd-execute`.** Resume behaviour is unchanged: tasks with a `Task <id>: complete` line are skipped. Only the file path changes.

### Session-wrap integration

- When the active spec has `progress.md`, the Quick Mode and Deep Mode digests gain a **Handoff** group. It holds one drafted `Handoff:` line built from the conversation and the tail of `progress.md`. It goes through the same Save all / Select / Skip approval as every other candidate.
- `session-wrap` treats `Ruling:`, `BLOCKED:`, `Fix:`, and `Finding:` lines written this session as extra sources for lesson and memory candidates.
- The closing summary reports "handoff written" or "handoff skipped".
- **Stop hook.** When files were written this session and the active spec has `progress.md`, the reminder adds "append a Handoff via session-wrap". The hook writes nothing.

### Versioning

- Plugin version becomes 5.0.0 (MAJOR), because a skill-visible artifact is renamed. Both `plugin.json` and `marketplace.json` change, plus `CHANGELOG.md`.

## Non-Goals

- No cross-spec analysis, pattern mining, or automatic proposal of memory, rules, or skills. That is feature 032.
- No mutable status snapshot. Status is always derived from the log.
- No automatic writes by hooks. Hooks only read and remind.
- No rewriting of legacy 030 lines into the new prefixes.
- No backfilling `progress.md` for specs 001–029.

## Success Criteria

- No file in `skills/`, `agents/`, `scripts/`, `tests/`, `README.md`, or `docs/contributing.md` refers to `ledger.md` as the artifact. `grep` proves it.
- `docs/specs/030-lean-parallel-evidence-pipeline/progress.md` exists with the former ledger's content, and `ledger.md` no longer exists. `git log --follow` shows the rename.
- Hook tests show the following:
  - `SessionStart` output contains the last `Phase:` and `Handoff:` lines when `progress.md` exists, and no progress section when it does not;
  - `SubagentStart` emits the progress lines for a spec that has `progress.md` but no `spec.md`;
  - every hook is still a no-op outside an SDD project;
  - each hook finishes in under 5 seconds on a 2,000-line `progress.md`.
- A new session started on branch `031-…` after a phase transition shows the current phase and next action in its injected context, without the user restating them.
- `session-wrap` run on a session with an active `progress.md` presents a Handoff candidate. The line is appended only after approval.
- **Grammar check.** A test reads only `docs/specs/031-per-spec-progress-handoff/progress.md`. It checks that every line after the identity line is either blank or starts with one of the eight prefixes. The renamed 030 file is excluded because its legacy lines would fail.
- **Bootstrap.** The new writers do not exist yet when 031 starts, so the controller creates 031's `progress.md` by hand at the start of `sdd-specify`. It holds the identity line plus the `Phase: brainstorm` lines. From then on every phase appends to it.
- `tests/hooks/run_all.sh`, `tests/016-verify-skill-structure.sh`, and `jq .` on the three JSON configs pass.

## Architecture Decisions

- [Per-spec progress log](../../adr/031-per-spec-progress-log.md) — one committed, append-only `progress.md` per spec covering every phase, with eight typed line prefixes and status derived from the last `Phase:`/`Handoff:` lines; hard rename from `ledger.md`; MAJOR bump.

Inline decisions (not ADR-worthy):

- **Only the controller writes.** This avoids worktree integration conflicts; subagent results reach the log through the controller.
- **The handoff line is approval-gated** like every other `session-wrap` write.
- **The identity line names the spec directory, not `spec.md`.** The file exists before `spec.md` does.
- **The hook library is a new `lib/progress.sh`.** It is not added to `detect-active-spec.sh`, which keeps each library single-purpose.

## Out of Scope

- **Discussed and rejected:**
  - keeping the `ledger.md` name (Option A);
  - a mutable `progress.md` snapshot next to the ledger (Option B);
  - a read fallback for legacy `ledger.md` (the user chose a hard rename);
  - a MINOR bump.
- **Deferred to feature 032 (Self-Improvement):** a `sdd-retro` skill that:
  - scans every spec's `progress.md`;
  - clusters recurring rulings, blockers, fix rounds, and findings;
  - proposes memory entries, `.claude/rules/*` rules, steering edits, or draft skills via `writing-skills`;
  - asks for approval item by item.

  031 only guarantees the line grammar that 032 will parse.
