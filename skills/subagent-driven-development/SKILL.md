---
name: subagent-driven-development
description: Use when executing implementation plans with independent tasks in the current session
effort: high
---

# Subagent-Driven-Development

## Overview

<examples>
<example>
<context>plan.md has 8 tasks where task 4 depends on output from task 3, and task 7 depends on task 6.</context>
<correct>Dispatch the `implementer` agent for tasks 1–2 (in worktrees if the wave check passes), then task 3, then task 4 after task 3 is integrated — respecting the dependency chain.</correct>
<incorrect>Dispatch all 8 tasks concurrently — dependent tasks fail or produce wrong results when prerequisites are incomplete.</incorrect>
</example>
</examples>

Execute plan tasks by dispatching a fresh `implementer` agent (`agents/implementer.md`) per task, each following TDD end-to-end.

**Core principle:** fresh `implementer` per task + TDD red-green-refactor. The implementer's failing-test-then-passing-test cycle is the quality gate. No per-task reviewer runs; one `sdd-superpowers:sdd-review` runs at the end.

## When to Use

- `sdd-execute` invoked in Parallel mode with a committed `plan.md`
- Tasks are mostly independent; tightly coupled tasks are sequenced or split first

Users never invoke this skill directly; `sdd-execute` calls it.

## The Process

1. Read `plan.md` and `spec.md` once. Create a TodoWrite entry per task.
2. Run the pre-dispatch conflict scan (below).
3. Record the base SHA (`git rev-parse HEAD`).
4. Dispatch the `implementer` agent for the task. Pass the task heading, plan and spec paths, branch, and base SHA. The agent reads only its task section.
5. Handle the reported status (below).
6. Integrate and mark the task complete; write the ledger line per `sdd-superpowers:sdd-execute` reference.
7. Repeat for the next task. When all tasks are done, return control to `sdd-execute` for the single review.

For waves of 2+ tasks, each dispatch also carries `isolation: "worktree"`, all agents of the wave go in one message, and integration follows `sdd-superpowers:sdd-execute` reference.

## Pre-Dispatch Conflict Scan

Before the first dispatch, scan `plan.md` once and record it in TodoWrite:

- Tasks that contradict each other or the plan's Global Constraints.
- One entry per pair of tasks sharing a file or interface.

If the scan is clean, proceed. If it finds a conflict, rule on it (spec binding, plan is its argument) and record `Ruling:` in the ledger before Task 1.

## Model Selection

Every dispatch names the `implementer` agent, which pins its model in its definition. Never leave the model to inheritance. To escalate after a task's second failure, re-dispatch the same `implementer` with a dispatch-time `model: opus` override.

## Handling Implementer Status

- **DONE:** integrate, commit via `sdd-superpowers:using-git`, mark complete.
- **DONE_WITH_CONCERNS:** correctness or scope concerns are fixed first; observations are noted, then proceed.
- **NEEDS_CONTEXT:** provide the missing context and re-dispatch the `implementer`.
- **BLOCKED:** add context and re-dispatch, escalate with `model: opus`, split the task, or escalate to the human if the plan is wrong.

Never retry unchanged. If the implementer is stuck, something must change.

## Integration

- **Invoked by:** `sdd-superpowers:sdd-execute`
- **Each `implementer` uses:** `sdd-superpowers:test-driven-development`
- **Commits:** `sdd-superpowers:using-git`
- **Upstream:** `sdd-superpowers:sdd-plan` creates `plan.md`
- **Downstream (owned by the caller):** `sdd-superpowers:sdd-review`, then `sdd-superpowers:finishing-a-development-branch`

## Constraints

- Does NOT dispatch dependent tasks concurrently
- Does NOT let a subagent inherit the session history
- Does NOT dispatch without naming the `implementer` agent or an explicit model

## Error Handling

- **A subagent returns a failure**: Do not dispatch the next dependent task. Add context, re-dispatch, or escalate; debug with systematic-debugging when stuck.
- **Tasks appear parallelizable but share a file**: Run them sequentially.
- **User requests gate bypass**: The gate is "no concurrent dispatch for dependent tasks." Explain the failure mode. Offer to map the dependency graph first.
