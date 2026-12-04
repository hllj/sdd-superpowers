# Feature 030: Lean, Parallel, Evidence-Gated SDD Pipeline

**Status:** Approved
**Version:** 1.0.1
**Created:** 2026-12-04
**Branch:** `030-lean-parallel-evidence-pipeline`
**PRD:** [prd.md](prd.md)

---

## Changelog

| Version | Date | Change |
|---------|------|--------|
| 1.0.0 | 2026-12-04 | Initial approved spec |
| 1.0.1 | 2026-12-04 | PATCH: AC-1.7 target changed from an absolute "under 2,000 words" to "at most 50% of the original plan's word count". Spec 028 has no spec.md, so an absolute target is unreliable; the relative reduction measures the intent. User-approved during final review. |

---

## Problem Statement

Four linked problems cost SDD Superpowers users time and money:

1. **Plans are too long.** Every step must carry full code, so recent plans run 6,000–7,500 words. They are slow to write and approve, and they drift from the code that ships.
2. **Execution is sequential.** Parallel groups share one working tree, so they are rarely safe to use.
3. **Model cost is high.** Model choice is pinned in skill frontmatter, the reviewer inherits the session model, and review re-runs in a loop.
4. **"Done" is not provable.** Nothing measures whether the branches a change introduces are exercised, and nothing durable records the proof.

This feature makes plans contract-level, runs independent tasks in parallel on a mid-tier model, puts judgment work on the most capable model, and blocks merge until committed evidence proves the feature is complete.

## Goals

- A plan carries interfaces and test cases, not implementation code. The one exception is Wave 0, which contains real stubs and failing contract tests.
- Independent tasks in a wave run concurrently, each in an isolated workspace, and are integrated into linear feature-branch history.
- Models are assigned per role: implementers on the mid-tier model, and the reviewer and spec-challenger on the most capable model. No dispatch inherits the session model by accident.
- A feature has exactly one whole-branch review and at most one fix pass.
- Completion is proven by a committed `evidence.md` that includes diff branch coverage. Merge is blocked until it is PASS.
- The specification front-end discovers intent first, classifies the request (spike / bounded / architectural), and stress-tests the draft spec with an adversarial agent.
- Redundant skills and templates are removed, and the plugin is released as 4.0.0.

## Non-Goals

- Built-in coverage parsers per language. Coverage tooling is declared by the project.
- Per-task review during execution.
- A session-diagnosis skill.
- Changes to branch-naming or commit-message conventions.
- A re-review after the fix pass.
- Amending `foundation.md`.
- Making `using-git` Operation E auto-triggered. It stays a manual entry point.
- Batching small same-shape tasks into one dispatch.

## Users and Context

**Primary users:** Claude, which reads the SDD skill prose and drives specify → plan → execute → review at runtime.
**Secondary users:** SDD practitioners, who:
- answer specification questions;
- approve specs and plans;
- choose an execution mode;
- approve rulings and deferred findings before merge.

**Usage context:** Every feature built in an SDD project with the plugin installed. This repo dogfoods the plugin, so feature 030 itself must pass the new gate.

**User mental model:**
- **Spec:** says what.
- **Plan:** says which pieces, in which order, and with which interfaces.
- **Evidence:** proves it.
- **Ruling:** a decision the agent made on the user's behalf, visible and reversible.

## User Stories

### Story 1: Contract-level plan

**As a** practitioner approving a plan
**I want** the plan to show tasks, interfaces, tests, and waves without implementation code
**So that** I can review it quickly and it does not drift from the shipped code

**Acceptance criteria:**

- [ ] **AC-1.1** Given an approved spec, When `sdd-plan` writes `plan.md`, Then the header contains Goal, a `Spec:` path, Global Constraints copied verbatim from the spec, and a Review Focus section with at most 5 entries.
- [ ] **AC-1.2** Given a written plan, When any task is inspected, Then it lists `Files`, `Interfaces` (Consumes/Produces with exact signatures), test cases (name + Given/When/Then + expected result), `Implements`, `Depends on`, and `Wave`.
- [ ] **AC-1.3** Given a written plan, When it is scanned for fenced code blocks, Then none appear outside the Wave 0 section.
- [ ] **AC-1.4** Given a Review Focus entry, When the plan is inspected, Then exactly one task names a test case that pins that entry.
- [ ] **AC-1.5** Given the plan is saved, When `sdd-plan` hands off, Then it offers Parallel and Native, recommends one, and gives a one-sentence reason drawn from the plan's content.
- [ ] **AC-1.6** Given the `sdd-plan` template and skill files, When `tests/016-verify-skill-structure.sh` runs, Then it fails if the plan template contains a fenced code block outside its Wave 0 section.
- [ ] **AC-1.7** Given spec 028, When it is re-planned once under the new template, Then the resulting plan's word count is at most 50% of the original 028 plan's word count, and both counts are recorded in feature 030's `evidence.md`.

### Story 2: Parallel wave execution

**As a** practitioner running a plan
**I want** independent tasks to run concurrently in isolated workspaces
**So that** wall-clock time drops without tasks corrupting each other

**Acceptance criteria:**

- [ ] **AC-2.1** Given a wave with two or more tasks, When `sdd-execute` prepares to dispatch it, Then it verifies two conditions before dispatching and writes the result to the ledger: the tasks' file sets are pairwise disjoint, and each task consumes only interfaces committed in an earlier wave.
- [ ] **AC-2.2** Given a wave that fails either check in AC-2.1, When `sdd-execute` handles it, Then the conflicting tasks run sequentially and a `Ruling:` line records why.
- [ ] **AC-2.3** Given a wave that passes both checks, When it is dispatched, Then each task runs as a separate implementer agent in its own worktree created from the current feature-branch HEAD, and all of the wave's agents are dispatched in a single message.
- [ ] **AC-2.4** Given a wave with exactly one task, When it runs, Then no worktree is created and the task runs in the feature-branch working tree.
- [ ] **AC-2.5** Given all agents in a wave have reported DONE, When the controller integrates them, Then each task branch is rebased onto the feature branch and fast-forwarded in plan task order, and the task branch is deleted afterwards.
- [ ] **AC-2.6** Given a task has just been integrated, When the controller runs the full suite, Then integration is green when that task's own tests pass and no test that passed before this integration now fails. Wave 0 tests owned by tasks not yet integrated may still fail.
- [ ] **AC-2.7** Given a wave is fully integrated, When the controller runs the full suite, Then every test owned by that wave passes. If any fails, the wave is not complete.
- [ ] **AC-2.8** Given a rebase conflict or a non-green integration for a task, When it fails the first time, Then the controller rebase-retries or re-dispatches that task on the new HEAD. When the same task fails a second time, it is re-dispatched with a dispatch-time override to the most capable model.
- [ ] **AC-2.9** Given the integrated feature branch, When `git log` is inspected, Then history is linear (no merge commits from task integration) and contains each task's individual commits.

### Story 3: Model per role

**As a** practitioner paying for model usage
**I want** each role to run on a deliberately chosen model
**So that** cheap work is cheap and judgment work is strong

**Acceptance criteria:**

- [ ] **AC-3.1** Given the plugin's `agents/` directory, When it is inspected, Then `implementer.md` declares the mid-tier model (sonnet), `code-reviewer.md` declares the most capable model (opus), and `spec-challenger.md` declares the most capable model (opus).
- [ ] **AC-3.2** Given `sdd-execute`'s SKILL.md frontmatter, When it is inspected, Then it declares no `model` field.
- [ ] **AC-3.3** Given `sdd-brainstorm`'s and `sdd-specify`'s SKILL.md frontmatter, When they are inspected, Then each declares the most capable model (opus).
- [ ] **AC-3.4** Given any dispatch instruction in `sdd-execute`, `subagent-driven-development`, or `sdd-review`, When it is read, Then it names an agent definition or an explicit model. None leaves the model to inheritance.

### Story 4: Native execution

**As a** practitioner with a small or tightly coupled plan
**I want** the session to implement the plan itself
**So that** I avoid per-task dispatch cost

**Acceptance criteria:**

- [ ] **AC-4.1** Given the user selects Native at handoff, When `sdd-execute` runs, Then the session implements each task itself following `test-driven-development`, without dispatching implementer agents and without creating worktrees.
- [ ] **AC-4.2** Given Native mode, When each task completes, Then the same ledger completion line as parallel mode is recorded (AC-5.2).
- [ ] **AC-4.3** Given Native mode completes all tasks, When review begins, Then the same single final review (Story 6) runs.
- [ ] **AC-4.4** Given the user selects Parallel, When `sdd-execute` runs, Then the rule "never implement work units directly in this session" still applies.

### Story 5: Ledger and rulings

**As a** practitioner
**I want** every decision the agent made on my behalf recorded and shown to me
**So that** I can find and reverse wrong calls

**Acceptance criteria:**

- [ ] **AC-5.1** Given execution starts, When `sdd-execute` sets up, Then `docs/specs/NNN-slug/ledger.md` exists and its first line names the plan file path.
- [ ] **AC-5.2** Given a task completes, When it is recorded, Then the ledger gains a line `Task <N>: complete (commits <base7>..<head7>, tests: <command> → <result>)` taken from a test run in this session.
- [ ] **AC-5.3** Given the controller resolves an ambiguity, conflict, or plan defect without stopping, When it acts, Then the ledger gains `Ruling: <decision> — <why> — <cost if wrong>` before the action takes effect.
- [ ] **AC-5.4** Given execution and review end, When the controller writes its final message, Then the message lists every ledger `Ruling:` line under "Rulings I made", in ledger order. No ruling is omitted.
- [ ] **AC-5.5** Given one of the four stop conditions occurs (irreversible action, security-sensitive action, side effect outside the worktree, plan broken beyond ruling), When the controller meets it, Then it stops and asks the user instead of ruling.

### Story 6: Single final review and single fix pass

**As a** practitioner
**I want** one strong review of the whole branch, with every fix proven by a test
**So that** review cost is bounded and fixes are trustworthy

**Acceptance criteria:**

- [ ] **AC-6.1** Given all tasks are complete, When `scripts/review-package.sh <spec-dir> <base> <head>` runs, Then it writes one file containing the diff, spec, plan (or the mini-spec's ACs for bounded work), Review Focus, the ledger's `Ruling:` lines, and coverage output, and prints that file's path.
- [ ] **AC-6.2** Given `review-package.sh` receives an empty range, When it runs, Then it exits non-zero and writes no package.
- [ ] **AC-6.3** Given `review-package.sh` receives a `<head>` that does not descend from `<base>`, When it runs, Then it exits non-zero and writes no package.
- [ ] **AC-6.4** Given a package exists, When `sdd-review` runs, Then it dispatches exactly one `code-reviewer` agent on the most capable model, with the package path.
- [ ] **AC-6.5** Given the reviewer runs, When it reports, Then its report contains:
  - an AC→test matrix with `file:line`;
  - contract-drift findings;
  - quality findings graded Critical/Important/Minor;
  - a verdict for each Review Focus entry;
  - a "Declined to judge" list;
  - the test and coverage commands it ran, with their output.
- [ ] **AC-6.6** Given behavior the spec does not mention, When the reviewer grades it, Then it grades by what a reasonable user would expect. Spec silence alone does not make a crash Minor.
- [ ] **AC-6.7** Given Critical or Important findings, When the fix pass runs, Then each fix has a test that fails before the fix and passes after it, the full suite is green after the pass, and the ledger records `Final: fixed <finding> — <test> RED→GREEN`.
- [ ] **AC-6.8** Given a Minor finding, When it is triaged, Then it is recorded as `Final: minor (deferred): <summary>` and does not enter the fix pass.
- [ ] **AC-6.9** Given a Critical or Important finding the controller decides not to fix, When it decides, Then the ledger records a `Ruling:` line for it.
- [ ] **AC-6.10** Given the fix pass ends, When the pipeline continues, Then no second review or second fix pass is dispatched.
- [ ] **AC-6.11** Given a user directly asks for a code review outside the pipeline, When the request is routed, Then `sdd-review` handles it.

### Story 7: Evidence file and PASS rule

**As a** practitioner deciding to merge
**I want** one committed file that proves every AC and every changed branch
**So that** "done" is verifiable rather than claimed

**Acceptance criteria:**

- [ ] **AC-7.1** Given the reviewer has run, When it writes `docs/specs/NNN-slug/evidence.md`, Then the file contains:
  - one row per AC with the test, command, output excerpt, and commit SHA;
  - a diff branch coverage table;
  - each uncovered changed branch, with either a covering test or a `Ruling:` line;
  - a Rulings list and a Deferred minors list;
  - a `Status:` line.
- [ ] **AC-7.2** Given a fix pass has run, When `evidence.md` is updated, Then the controller has re-run the test and coverage commands in that update, and the recorded output comes from those runs.
- [ ] **AC-7.3** Given diff branch coverage is below `branch-threshold`, When status is evaluated, Then `Status` is FAIL regardless of rulings.
- [ ] **AC-7.4** Given an uncovered changed branch with neither a test nor a ruling, When status is evaluated, Then `Status` is FAIL.
- [ ] **AC-7.5** Given coverage meets the threshold and every uncovered branch is resolved, When the controller presents the Rulings and Deferred minors lists, Then `Status` stays FAIL until the user explicitly approves both lists, and becomes PASS only after that approval.
- [ ] **AC-7.6** Given `coverage-format: unsupported`, When the reviewer builds `evidence.md`, Then it lists every branch in the diff by hand, maps each one to a test or a ruling, and replaces the threshold check with "every enumerated branch resolved".

### Story 8: Coverage configuration

**As a** practitioner on any language stack
**I want** to declare how coverage is measured
**So that** the gate works without the plugin knowing my stack

**Acceptance criteria:**

- [ ] **AC-8.1** Given `steering/test-strategy.md`, When it is inspected, Then it declares `coverage-command`, `coverage-format` (one of `lcov`, `cobertura`, `gcovr-json`, `unsupported`), and `branch-threshold`.
- [ ] **AC-8.2** Given `branch-threshold` is absent, When the gate evaluates, Then it uses 90.
- [ ] **AC-8.3** Given a new project is initialized, When `sdd-init` writes `test-strategy.md`, Then it proposes values for the three fields based on the detected stack, and the user confirms them.
- [ ] **AC-8.4** Given an existing project whose `test-strategy.md` lacks the fields, When the `sdd-init` doctor check runs, Then it reports the missing fields.

### Story 9: Merge gate

**As a** project maintainer
**I want** a local merge of an unproven feature into main to be refused mechanically
**So that** the evidence gate holds even when a skill step is skipped

**Acceptance criteria:**

- [ ] **AC-9.1** Given `finishing-a-development-branch` runs for a feature ≥030, When `evidence.md` is missing or not PASS, Then it refuses every integration option (local merge and PR) and names the missing evidence.
- [ ] **AC-9.2** Given HEAD is main or master and the source branch is `NNN-*` with NNN ≥ 030, When a Bash command `git merge <source>` is attempted and that spec's `evidence.md` is missing, Then the hook denies it.
- [ ] **AC-9.3** Given the same conditions but `evidence.md` has `Status: FAIL`, When `git merge` is attempted, Then the hook denies it.
- [ ] **AC-9.4** Given the same conditions but `evidence.md` has `Status: PASS`, When `git merge` is attempted, Then the hook allows it.
- [ ] **AC-9.5** Given the source branch has no `NNN-` prefix, When `git merge` is attempted, Then the hook allows it.
- [ ] **AC-9.6** Given the source branch maps to a spec numbered ≤029, When `git merge` is attempted, Then the hook allows it.
- [ ] **AC-9.7** Given HEAD is not main or master, When `git merge` is attempted, Then the hook allows it.
- [ ] **AC-9.8** Given a directory without `docs/specs/`, When any Bash command runs, Then the hook exits 0 with no output.
- [ ] **AC-9.9** Given a Bash command that is not `git merge`, When it runs, Then the hook allows it.

### Story 10: Request classification

**As a** practitioner with requests of varying size
**I want** ceremony to scale with the request
**So that** small changes do not pay for a full pipeline

**Acceptance criteria:**

- [ ] **AC-10.1** Given a new request, When `sdd-workflow` handles it, Then before asking its first question it states a classification (spike, bounded, or architectural) and invites the user to override it.
- [ ] **AC-10.2** Given a request ambiguous between two paths, When it is classified, Then the heavier path is chosen.
- [ ] **AC-10.3** Given hidden complexity appears mid-task, When it is detected, Then the path is upgraded and the upgrade is announced. A path is never downgraded mid-task.
- [ ] **AC-10.4** Given a spike, When it completes, Then it reports a recommendation and leaves no committed changes.
- [ ] **AC-10.5** Given a bounded request, When it is specified, Then `spec.md` contains only Problem, Acceptance Criteria, Contracts, and Out of Scope, and requires `Status: Approved` before execution.
- [ ] **AC-10.6** Given an approved bounded mini-spec, When execution starts, Then there is no `spec-challenger` pass and no `plan.md`, Native mode runs with the mini-spec's ACs as the task list, and Stories 6, 7 and 9 apply unchanged.

### Story 11: Intent-first, challenged specification

**As a** practitioner
**I want** the agent to understand why I want something and to probe my spec for gaps
**So that** the spec captures what I actually need before planning starts

**Acceptance criteria:**

- [ ] **AC-11.1** Given `sdd-brainstorm` or `sdd-specify` starts on a new idea, When it asks its first question, Then a codebase exploration agent has already run and its findings are not re-asked.
- [ ] **AC-11.2** Given the purpose of the request is unknown, When the first question is asked, Then it is about intent or intended use, not about features.
- [ ] **AC-11.3** Given enough context is gathered, When the agent summarizes, Then it writes back its understanding and labels what the user said separately from what the agent assumed, and invites correction.
- [ ] **AC-11.4** Given a draft architectural spec, When `sdd-specify` reaches self-review, Then it dispatches `spec-challenger` with the spec path, and the agent returns edge cases, missing contracts, and questions.
- [ ] **AC-11.5** Given challenger questions, When the session processes them, Then it asks the user one question per message. It stops when no remaining question would change the spec, and it records each answer in the spec.
- [ ] **AC-11.6** Given a user approves an idea or a design in chat, When the next artifact (spec or plan) is written, Then that artifact still requires its own explicit approval.
- [ ] **AC-11.7** Given a feature with stored data or an exposed interface, When its spec is written, Then data-model and contract details live in the spec's Design/Contracts section, and no separate `data-model.md`, `contracts/api.md`, or `quickstart.md` is produced.

### Story 12: Cuts and release

**As a** plugin maintainer
**I want** redundant skills and templates removed
**So that** there is one source of truth per concern

**Acceptance criteria:**

- [ ] **AC-12.1** Given the repo, When `skills/` is listed, Then `sdd-tasks`, `dispatching-parallel-agents`, and `requesting-code-review` do not exist.
- [ ] **AC-12.2** Given `skills/sdd-plan/`, When it is listed, Then `data-model-template.md` and `contracts-api-template.md` do not exist.
- [ ] **AC-12.3** Given `sdd-review`, When its content is read, Then it has no Mode A spec-completeness procedure.
- [ ] **AC-12.4** Given `skills/`, `agents/`, `hooks/`, `scripts/`, `README.md`, `CLAUDE.md`, and `.claude/CLAUDE.md`, When they are searched for the removed skill names, removed template names, and "Mode A", Then there are no matches outside changelog/history text.
- [ ] **AC-12.5** Given `plugin.json` and `marketplace.json`, When they are read, Then both declare version `4.0.0` and both pass `jq .`.
- [ ] **AC-12.6** Given the memory entries `feedback_sdd_execute_subagent_dispatch.md`, `feedback_superpowers_consolidation_pattern.md`, `feedback_sdd_execute_worktree_branch_rename.md`, and `feedback_exit_worktree_not_proactive.md`, When they are read, Then each states how this feature changes or bounds it.

## Functional Requirements

### FR-1: Plan Format

**Must:**
- Header: Goal, `Spec:` path, Global Constraints (verbatim from spec), Review Focus (≤5 entries).
- Per task: Files, Interfaces (Consumes/Produces with exact signatures), test cases (name, Given/When/Then, expected), `Implements: FR-x/AC-x`, `Depends on`, `Wave`.
- Wave 0 contains real interface stubs and failing contract tests. It is the only place fenced code is allowed.
- Treat these as plan failures:
  - a task missing signatures or test cases;
  - "handle edge cases" without named cases;
  - references to undefined interfaces.

**Must not:**
- Include implementation code or test code outside Wave 0.
- Produce `data-model.md`, `contracts/api.md`, or `quickstart.md`.

### FR-2: Wave Scheduling and Integration

**Must:**
- Check file disjointness and earlier-wave interface dependency before every multi-task wave, and record the result in the ledger.
- Dispatch each task of a multi-task wave as an `implementer` agent with worktree isolation, from the feature-branch HEAD, with all agents in one message.
- Integrate by rebase + fast-forward in plan task order, run the full suite after each integration, and delete task branches.
- Apply the green-between-integrations rule (AC-2.6) and the wave-end rule (AC-2.7).
- Escalate a task's second failure via a dispatch-time model override.

**Must not:**
- Create merge commits during task integration.
- Create worktrees for single-task waves or Native mode.
- Auto-invoke `using-git` Operation E.

### FR-3: Model Assignment

**Must:**
- Declare models in agent definitions: `implementer`: sonnet; `code-reviewer`: opus; `spec-challenger`: opus.
- Pin opus in the `sdd-brainstorm` and `sdd-specify` frontmatter.
- Every dispatch names an agent definition or an explicit model.

**Must not:**
- Pin a model in the `sdd-execute` frontmatter.
- Leave any dispatch to inherit the session model.

### FR-4: Execution Modes

**Must:**
- Offer Parallel and Native at plan handoff, with a recommendation and a reason.
- In Native mode, have the session implement tasks itself under TDD, with the same ledger and the same final review.

**Must not:**
- Implement tasks directly in the session when Parallel was selected.

### FR-5: Ledger

**Must:**
- Keep `docs/specs/NNN-slug/ledger.md`, committed, whose first line names the plan path.
- Record wave checks, task completion lines (AC-5.2), and `Ruling:` lines before the ruled action takes effect.
- List every ruling in the final message.

**Must not:**
- Stop for anything other than the four stop conditions.

### FR-6: Final Review

**Must:**
- `scripts/review-package.sh` writes a single package and rejects empty or non-descendant ranges.
- Dispatch exactly one `code-reviewer` (opus), which re-runs the test and coverage commands itself.
- Run one fix pass for Critical/Important findings, each fix RED→GREEN, with a full green suite at the end.
- Record Minor findings as deferred.
- `sdd-review` is the single review skill and also serves ad hoc review requests.

**Must not:**
- Dispatch a re-review or a second fix pass.
- Retain a Mode A spec-completeness procedure.

### FR-7: Evidence

**Must:**
- `docs/specs/NNN-slug/evidence.md` contains the sections in AC-7.1.
- PASS requires all three of:
  1. diff branch coverage ≥ threshold (or, for `unsupported`, all enumerated branches resolved);
  2. every uncovered branch resolved by a test or a ruling;
  3. explicit user approval of the Rulings and Deferred minors lists.
- Recorded command output comes from runs made during the same update.

**Must not:**
- Let a ruling satisfy the coverage threshold.
- Set PASS before user approval.

### FR-8: Coverage Configuration

**Must:**
- `test-strategy.md` declares `coverage-command`, `coverage-format`, and `branch-threshold`; the threshold defaults to 90.
- `sdd-init` proposes values for the detected stack.
- The `sdd-init` doctor check reports missing fields.

### FR-9: Merge Gate

**Must:**
- `finishing-a-development-branch` refuses every integration option for features ≥030 without a PASS `evidence.md`.
- A PreToolUse hook on Bash behaves as specified in AC-9.2 to AC-9.9.
- The hook resolves the spec from the merge source branch's `NNN-` prefix.
- The hook follows `hook-scripts.md`: payload read from stdin, `detect_sdd_project` first, the canonical deny template, shared logic in `scripts/hooks/lib/`, and a test file with negative paths.

**Must not:**
- Write files or log to disk when denying.
- Gate unprefixed branches or specs ≤029.

### FR-10: Request Classification

**Must:**
- `sdd-workflow` states a classification before its first question.
- Ambiguity resolves to the heavier path.
- A path can be upgraded but never downgraded.
- Spike leaves no committed changes.
- Bounded produces an approved mini-spec and then runs Native → final review → evidence → gate.

### FR-11: Specification Front-End

**Must:**
- Run codebase exploration before the first question.
- Ask about intent first.
- Write back the agent's understanding, separating what the user said from what the agent assumed.
- For architectural specs, dispatch `spec-challenger` and ask its questions one per message until none would change the spec.
- Approval applies only to the artifact presented.
- Data-model and contract details go in the spec's Design/Contracts section.

**Must not:**
- Treat approval of an idea or design as approval of a spec or plan.

### FR-12: Removals and Release

**Must:**
- Delete `sdd-tasks`, `dispatching-parallel-agents`, `requesting-code-review`, and the two plan templates.
- Remove Mode A from `sdd-review`.
- Leave no stale references (AC-12.4).
- Set version 4.0.0 in both manifests.
- Update the four memory entries.

## Non-Functional Requirements

### Performance

- The merge-gate hook completes in under 5 seconds and uses only file reads, grep, and git plumbing. No network calls.
- `review-package.sh` completes in under 10 seconds for a diff of up to 5,000 changed lines.

### Security

- The merge-gate hook never executes content read from `evidence.md` or from branch names. Branch names are matched with a fixed pattern only, and no `eval` is used.

### Reliability

- Every new or changed skill stays within the `skill-writing.md` word limits and passes `tests/016-verify-skill-structure.sh`.
- `bash tests/hooks/run_all.sh` passes, including the new hook's tests.
- Each phase in the PRD's phase order leaves the pipeline usable. No skill references a skill that has not yet been created or that was already removed in an earlier phase.

## Error Scenarios

| Scenario | Expected Behavior |
|----------|-------------------|
| Two tasks in one wave list the same file | Wave check fails; conflicting tasks run sequentially; `Ruling:` recorded |
| Task branch fails to rebase onto the feature branch | Rebase-retry or re-dispatch on the new HEAD; second failure escalates to opus |
| Worktree creation is denied by the sandbox or permissions | That wave runs sequentially in place; `Ruling:` recorded |
| Implementer reports BLOCKED or NEEDS_CONTEXT | Controller adds context, re-dispatches, or escalates the model. It never retries unchanged |
| `coverage-command` is missing from steering | Reviewer marks coverage FAIL and asks the user to declare it. Evidence stays FAIL |
| `coverage-command` exits non-zero | Evidence records the failure output; Status FAIL |
| `review-package.sh` gets an empty or non-descendant range | Exits non-zero with a message naming the range; no package |
| User declines to approve the rulings list | Status stays FAIL; the controller asks which rulings to reverse |
| `git merge` from main with source `NNN-*` (≥030) and evidence missing | Hook denies, naming the spec path and the missing evidence |
| Source branch name contains shell metacharacters | Hook treats it as a literal string; no command execution |
| A spike accumulates code the user wants to keep | Path upgrades to bounded or architectural; the spike code is not committed as-is |

## Open Questions

None. All questions were resolved during brainstorm; see [prd.md](prd.md) and the four `docs/adr/030-*.md` records.

## Out of Scope (Future Considerations)

- A recorded demo or "proof movie" artifact.
- A nested mid-tier controller for subagent-driven execution.
- Batching small same-shape tasks into a single dispatch.
- Server-side merge protection (`gh pr merge`, web UI). Only the skill layer covers these.
- Built-in coverage parsers per stack.
