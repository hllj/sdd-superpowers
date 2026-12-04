# PRD: Lean, Parallel, Evidence-Gated SDD Pipeline

**Date:** 2026-12-04
**Feature:** 030-lean-parallel-evidence-pipeline

## Problem

SDD Superpowers users experience four linked problems in the feature pipeline:

1. **Plans are too long.** `sdd-plan` requires full code for every step; recent plans run 6,000–7,500 words, cost many Opus tokens to write, take long to review, and drift from the code that actually ships.
2. **Execution is slow.** Work units run sequentially; the loosely defined "parallel groups" share one working tree and are rarely safe to use.
3. **Model cost is high.** Model choice is pinned in skill frontmatter (`sdd-execute: sonnet` switches the controller too), the `code-reviewer` agent inherits the session model, and the 026 follow-up review loop re-runs whole-branch reviews.
4. **"Done" is not trustworthy.** Completion is claimed from an AC→test matrix and a test run; nothing measures whether the branches introduced by the diff are exercised, and no durable artifact proves the feature is finished.

The upstream `obra/superpowers` 6.4.1 release addresses parts of this (Review Focus, rulings ledger, single fix pass, review packaging, native execution, intent-first brainstorming, spike/bounded/architectural paths), but still writes full code into plans and forbids parallel implementers.

## Users & Context

**Primary users:** Claude — reads the SDD skill prose and drives specify → plan → execute → review at runtime.

**Secondary users:** SDD practitioners — answer specification questions, approve specs and plans, choose an execution mode, and decide on rulings and deferred findings before merge.

**Touches:** `sdd-workflow`, `sdd-brainstorm`, `sdd-specify`, `sdd-plan`, `sdd-execute`, `subagent-driven-development`, `sdd-review`, `finishing-a-development-branch`, `sdd-init`, `using-git`, `agents/`, `hooks/hooks.json`, `scripts/hooks/`, `.claude/memory/steering/test-strategy.md` schema, and the removal of `sdd-tasks`, `dispatching-parallel-agents`, and `requesting-code-review`.

## Goals

### Front-end (specification)

- `sdd-workflow` classifies each request as spike, bounded, or architectural and states the classification before the first question. Ambiguity takes the heavier path; the path can be upgraded mid-task but never downgraded.
- **Spike** produces an answer and makes no committed changes; anything built is throwaway, which keeps it consistent with Foundation Principle 1.
- **Bounded** follows mini-spec → Native → Opus final review → `evidence.md`:
  - The mini-spec is one page (`spec.md`: Problem, AC, Contracts, Out of scope) and still requires `Status: Approved`.
  - It skips `spec-challenger` and has no `plan.md`; the mini-spec's ACs are the task list.
  - It runs Native execution, then the same final review, evidence, and merge gate as architectural work.
- **Architectural** runs the full pipeline.
- `sdd-brainstorm` and `sdd-specify` pin `model: opus`.
- Both start with intent discovery and write back their understanding, separating what the user said from assumptions.
- An Explore agent reads the codebase before questions are asked.
- A new `spec-challenger` agent (Opus) reviews the draft spec and returns edge cases, missing contracts, and hard questions. The main session asks them one at a time until no question would change the spec. This replaces `sdd-review` Mode A.
- An approval applies only to the artifact actually presented.
- Data-model, API contract, and quickstart content moves from plan templates into the spec's Design/Contracts section.

### Plan

- Plans are contract-level (see ADR 030-contract-level-plans).
  - **Header:** Goal, `Spec:` pointer, Global Constraints copied verbatim from the spec, and Review Focus (≤5 implied failure modes, each pinned by a test in its owning task).
  - **Each task:** Files, Interfaces (Consumes/Produces with exact signatures), test cases (name + Given/When/Then + expected), `Implements`, `Depends on`, `Wave`.
  - **No code:** no implementation code and no test code, except Wave 0. Wave 0 commits real interface stubs and failing contract tests.
- The plan handoff offers Parallel or Native, recommends one, and gives a one-sentence reason drawn from the plan.

### Execute

- Waves with ≥2 tasks run in parallel by default (see ADR 030-parallel-wave-worktree-execution).
  - Each task runs as an `implementer` agent (Sonnet) in its own worktree.
  - Tasks share a wave only if their file sets are disjoint and they consume only interfaces committed in an earlier wave. The controller checks both conditions before dispatch and records the check in the ledger.
  - After each wave, the controller rebases each task branch onto the feature branch and fast-forwards, running the full suite after each task.
  - **Green between integrations** means:
    - the integrated task's own tests pass;
    - no test that passed before this integration now fails.
    Wave 0 contract tests owned by tasks not yet integrated may still be red. At wave end, every test owned by the wave passes.
  - A second failure on the same task escalates it to Opus. Escalation re-dispatches the same `implementer` agent with a dispatch-time `model: opus` override; there is no separate agent definition.
- Single-task waves and Native mode run in place without worktrees.
- Model choice lives in agent definitions (`implementer`: sonnet, `spec-challenger`: opus, `code-reviewer`: opus). `sdd-execute` no longer pins a model, so the controller keeps the session model.
- A committed ledger `docs/specs/NNN/ledger.md` records the following, and the final message lists every ruling under "Rulings I made":
  - wave checks;
  - per-task completion lines (commit range, test command, result);
  - every decision the controller made, as `Ruling: <decision> — <why> — <cost if wrong>`.
- The four stop conditions are unchanged: irreversible action, security-sensitive action, side effect outside the worktree, and a plan broken beyond ruling.
- At wave end and at final verification, the project's full suite defines green, not only the task's own tests.

### Review and evidence

- `sdd-review` becomes the single final review. It absorbs Mode B and `requesting-code-review`, and still serves ad hoc review requests.
- `scripts/review-package.sh` writes one file containing: diff, spec, plan, Review Focus, ledger rulings, and coverage output. It rejects empty or non-descendant ranges. For bounded work, which has no `plan.md`, the package uses the mini-spec's ACs in place of the plan and Review Focus.
- One `code-reviewer` dispatch on Opus. The reviewer:
  - re-runs the test and coverage commands;
  - builds the AC→test matrix;
  - checks contract drift, code quality, and each Review Focus item;
  - judges behavior the spec does not mention by what a reasonable user would expect;
  - lists "Declined to judge" items.
- One fix pass: each Critical or Important finding gets a test that fails first, followed by the full suite. Minor findings are deferred. Findings left unfixed become rulings. There is no re-review (see ADR 030-single-final-review-single-fix-pass).
- `docs/specs/NNN/evidence.md` contains (see ADR 030-evidence-and-diff-branch-coverage-gate):
  - per-AC proof: test, command, output excerpt, SHA;
  - a diff branch coverage table;
  - each uncovered branch, with either a test or a `Ruling:` line;
  - Rulings and Deferred minors lists;
  - `Status: PASS|FAIL`.
- **Who writes `evidence.md`:**
  - The reviewer writes the first version, from commands it ran itself.
  - After the fix pass, the controller re-runs the test and coverage commands and records the fresh output. Copying earlier results is never allowed.
- **PASS rule.** `Status: PASS` requires all of:
  1. Diff branch coverage ≥ `branch-threshold`. A ruling cannot bring coverage below the threshold to PASS.
  2. Every uncovered changed branch has either a test or a `Ruling:` line.
  3. The user has explicitly approved the Rulings and Deferred minors lists.
  The controller may write rulings, but it sets PASS only after that approval.
- **Coverage settings.** `steering/test-strategy.md` declares `coverage-command`, `coverage-format` (lcov | cobertura | gcovr-json | unsupported), and `branch-threshold` (default 90). `sdd-init` suggests values for the detected stack.
- **`unsupported` stacks (e.g. Bash, Go).** The reviewer enumerates every branch in the diff by hand and maps each one to a test or a ruling, and the threshold check is replaced by "every enumerated branch resolved". This repo is Bash, so feature 030's own `evidence.md` uses this path.
- **Enforcement** has two layers:
  - **Skill layer.** `finishing-a-development-branch` refuses every integration option (local merge or PR) unless `evidence.md` says `Status: PASS`.
  - **Hook layer.** A new `PreToolUse` hook on Bash denies `git merge <source>` into main/master:
    - it resolves the spec from the source branch's `NNN-` prefix, not from the current branch;
    - it denies only when that spec is numbered ≥030 and its `evidence.md` is missing or not PASS;
    - source branches without an `NNN-` prefix (chore, release, spike) are allowed;
    - specs ≤029, which predate 4.0.0, are allowed.
  - **Not covered by the hook.** Remote merges (`gh pr merge`, web UI) rely on the skill layer alone.

### Cuts

- Delete `sdd-tasks`, `dispatching-parallel-agents` (logic folded into `sdd-execute` Waves), `requesting-code-review` (folded into `sdd-review`), and `sdd-review` Mode A.
- Delete `sdd-plan/data-model-template.md`, `contracts-api-template.md`, and the quickstart section.
- Bump plugin version to 4.0.0 in both `plugin.json` and `marketplace.json`, because skills are removed and the skill API changes.
- Update the memory entries this feature supersedes:
  - `feedback_sdd_execute_subagent_dispatch.md` — Native mode now allowed;
  - `feedback_superpowers_consolidation_pattern.md` — wave worktrees are on by default;
  - `feedback_sdd_execute_worktree_branch_rename.md` and `feedback_exit_worktree_not_proactive.md` — per-task worktree branches are rebased and deleted by the controller.

### Phase order

This repo dogfoods itself, so each phase must leave the pipeline usable:

1. **Plan template:** contract-level tasks, Waves, Review Focus, execution handoff.
2. **Execute:** `implementer` agent, waves and worktrees, ledger, Native mode, fold in `dispatching-parallel-agents`.
3. **Review and evidence:** `review-package.sh`, `code-reviewer` on Opus, `evidence.md`, PASS rule, steering fields, merge hook, `finishing-a-development-branch` gate.
4. **Front-end:** three paths, Opus pins, intent-first, Explore, `spec-challenger`, contracts into spec.
5. **Cuts:** delete the removed skills and templates, update memory entries, bump the version.

## Non-Goals

- Built-in coverage parsers per stack. Coverage tooling is declared in steering.
- Per-task reviews during execution. TDD plus the final review remain the only gates.
- A `diagnosing-superpowers` equivalent.
- Changing branch-naming or commit-message conventions in `docs/git-convention.md`.
- A re-review after the fix pass.
- Amending `foundation.md`. Bounded work still produces a (mini) spec, so Principle 1 holds.
- Making `using-git` Operation E auto-triggered. Wave worktrees use the harness `isolation: "worktree"` mechanism inside `sdd-execute`; Operation E stays manual.

## Success Criteria

- The plan template contains no implementation code blocks outside Wave 0. `tests/016-verify-skill-structure.sh` checks this.
- Re-planning spec 028 under the new template produces a plan at most 50% of the original's 6,273 words (spec v1.0.1). This is verified once, as a one-off check recorded in feature 030's `evidence.md`.
- A plan with two independent tasks in one wave dispatches both implementers concurrently, each in its own worktree, and produces linear feature-branch history containing both tasks' commits.
- No implementer dispatch inherits the session model. Implementers run on Sonnet (Opus only on escalation), and the reviewer and spec-challenger run on Opus.
- A feature branch numbered ≥030 cannot be merged locally into main/master unless its `evidence.md` is at `Status: PASS`. The hook test suite shows:
  - deny when `evidence.md` is missing or FAIL;
  - allow when it is PASS;
  - allow for source branches without an `NNN-` prefix;
  - allow for specs ≤029;
  - a no-op outside an SDD project.
- In every `evidence.md`:
  - each uncovered changed branch has either a covering test or a `Ruling:` line;
  - coverage meets the threshold, or every branch is enumerated for `unsupported` stacks;
  - test and coverage output come from fresh runs: by the reviewer, then by the controller after the fix pass;
  - PASS was set only after the user approved the rulings.
- The full pipeline has exactly one Opus whole-branch review and at most one fix pass.
- Every ruling made during execution appears in the final message's "Rulings I made" list.
- Removed skills no longer exist in `skills/`, and no remaining skill references them. `grep` across `skills/`, `agents/`, and `hooks/` finds no stale references.

## Architecture Decisions

- [Contract-level plans](../../adr/030-contract-level-plans.md) — plans carry interfaces and test cases, not code; Wave 0 commits real stubs and contract tests so parallel tasks share an executable contract.
- [Parallel wave worktree execution](../../adr/030-parallel-wave-worktree-execution.md) — waves with disjoint files run in parallel as Sonnet implementers in worktrees, integrated by rebase + fast-forward with a full suite run per task; supersedes the 003/025 opt-in-only rule for wave execution.
- [Evidence and diff branch coverage gate](../../adr/030-evidence-and-diff-branch-coverage-gate.md) — steering-declared coverage command, committed `evidence.md`, merge blocked unless PASS, enforced by skill and hook; uncovered branches allowed only with a visible ruling.
- [Single final review, single fix pass](../../adr/030-single-final-review-single-fix-pass.md) — one Opus review and one TDD-verified fix pass replace the 026 follow-up loop.

Inline decisions (not ADR-worthy):

- **Remove `sdd-tasks`.** The skill was already retired by spec 023.
- **Fold skills into existing ones,** following the project's consolidation pattern:
  - `dispatching-parallel-agents` into `sdd-execute`;
  - `requesting-code-review` into `sdd-review`.
- **Adopt the three-path classification** in `sdd-workflow`.
- **Pin Opus on `sdd-brainstorm` and `sdd-specify`.**
- **Add the `review-package.sh` script.**

## Out of Scope

- **Discussed and rejected:**
  - full code in plans (the superpowers style);
  - goal-and-AC-only plans;
  - parallel execution in a shared working tree;
  - `merge --no-ff` or squash integration (squash would lose the RED/GREEN commits that serve as TDD evidence);
  - a hard coverage threshold with no ruling escape;
  - warn-only coverage;
  - built-in coverage parsers;
  - keeping the 026 loop;
  - a scoped re-review after the fix pass;
  - an in-chat-only bounded path (it would require amending Foundation Principle 1).
- **Deferred:**
  - a `proving-it-works`-style demo artifact;
  - nested mid-tier controller (superpowers 6.4 opt-in);
  - batching small same-shape tasks into one dispatch.
