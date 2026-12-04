# ADR-030-parallel-wave-worktree-execution: Parallel Wave Execution in Worktrees by Default

**Status:** Accepted
**Date:** 2026-12-04
**Feature:** 030-lean-parallel-evidence-pipeline

## Context

`sdd-execute` runs work units sequentially except for loosely defined "parallel groups" sharing one working tree. Specs 003 and 025 decided worktree isolation is opt-in and never auto-triggered by `sdd-execute`. Superpowers 6.4.1 forbids parallel implementers outright, citing conflicts. The PRD requires lower wall-clock time and lower model cost without losing correctness.

Two kinds of conflict exist: file conflicts (two agents editing the same file) and semantic conflicts (two agents interpreting a shared interface differently). Worktrees solve the first only.

## Options Considered

### Option A: Sequential only (superpowers style)

**Pros:** No conflicts; simplest controller.
**Cons:** Wall-clock grows linearly with task count — fails the PRD's speed goal.

### Option B: Parallel in one shared working tree, disjoint files

**Pros:** No worktree setup.
**Cons:** Concurrent test runs and builds collide (shared build dirs, lockfiles, git index); one agent's red test pollutes another's signal.

### Option C: Waves of worktree-isolated implementers, rebase + fast-forward (chosen)

Tasks in one wave must (1) have disjoint file sets and (2) consume only interfaces committed in an earlier wave. Each task is an `implementer` agent (`model: sonnet`) dispatched with `isolation: "worktree"` from the feature-branch HEAD. After the wave, the controller rebases each task branch onto the feature branch and fast-forwards in task order, running the full suite after each. Green between integrations means the integrated task's own tests pass and no previously passing test regresses; Wave 0 contract tests owned by not-yet-integrated tasks may stay red until their task lands. Conflict or non-green → rebase-retry or re-dispatch on the new HEAD; a second failure re-dispatches the same `implementer` with a dispatch-time `model: opus` override. Single-task waves run in place.

**Pros:** File conflicts impossible within a wave; semantic conflicts bounded by Wave 0 contracts; linear history keeps per-task RED/GREEN commits as TDD evidence; failures attributable to one task.
**Cons:** Reverses specs 003/025; worktree setup cost per task; controller must verify the two wave conditions and merge carefully.

## Decision

**We chose Option C** because it is the only option meeting the PRD's wall-clock goal while keeping test signals isolated. The wave conditions plus Wave 0 address the semantic-conflict risk that led superpowers to forbid parallelism.

## Consequences

- Supersedes the spec 025 non-goal "never auto-triggered by sdd-execute" for wave execution only; `using-git` Operation E remains the manual entry point.
- Model choice moves from skill frontmatter to agent definitions: `implementer` = sonnet, `code-reviewer` = opus, `spec-challenger` = opus. `sdd-execute` drops `model: sonnet` so the controller keeps the session model.
- Native mode (session implements in place, no subagents) is a user-selectable alternative and supersedes the "always dispatch subagents" memory when chosen.
- The harness's auto-generated worktree branch names must not leak into the feature branch history (rebase onto the feature branch, then delete the task branch).
