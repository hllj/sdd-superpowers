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
<correct>Dispatch `implementer` for tasks 1–2 (worktrees if the wave check passes), then 3, then 4 after 3 is integrated.</correct>
<incorrect>Dispatch all 8 concurrently — dependent tasks fail without their prerequisites.</incorrect>
</example>
</examples>

Dispatch a fresh `implementer` agent (`agents/implementer.md`) per task, each following TDD end-to-end.

**Core principle:** fresh `implementer` per task + TDD red-green-refactor is the quality gate. No per-task reviewer; one `sdd-superpowers:sdd-review` runs at the end.

## When to Use

- `sdd-execute` invoked in Parallel mode with a committed `plan.md`
- Tasks mostly independent; coupled tasks sequenced or split first

Users never invoke this skill directly; `sdd-execute` calls it.

**REQUIRED READING before proceeding:** [reference.md](reference.md) — conflict scan detail, model selection, integration map.

## The Process

1. Read `plan.md` and `spec.md` once; TodoWrite entry per task.
2. Run the pre-dispatch conflict scan (below).
3. Record the base SHA (`git rev-parse HEAD`).
4. Dispatch `implementer`, passing task heading, plan and spec paths, branch, and base SHA; it reads only its task section.
5. Handle the reported status (below).
6. Integrate and mark the task complete; write the progress.md line (controller only) per `sdd-superpowers:sdd-execute` reference.
7. Repeat for the next task. When all tasks are done, return control to `sdd-execute` for the single review.

For waves of 2+ tasks, each dispatch also carries `isolation: "worktree"`, all agents of the wave go in one message, and integration follows `sdd-superpowers:sdd-execute` reference.

## Pre-Dispatch Conflict Scan

Before the first dispatch, scan `plan.md` once for contradicting tasks and tasks sharing a file or interface, and record it in TodoWrite. On a conflict, rule on it and record `Ruling:` in progress.md before Task 1. Detail in [reference.md](reference.md).

## Model Selection

Every dispatch names the `implementer` agent (it pins its own model); never leave the model to inheritance. After a task's second failure, re-dispatch with `model: opus`.

## Handling Implementer Status

- **DONE:** integrate, commit via `sdd-superpowers:using-git`, mark complete.
- **DONE_WITH_CONCERNS:** correctness or scope concerns are fixed first; observations are noted, then proceed.
- **NEEDS_CONTEXT:** provide the missing context and re-dispatch the `implementer`.
- **BLOCKED:** add context and re-dispatch, escalate with `model: opus`, split the task, or escalate to the human if the plan is wrong.

Never retry unchanged.

## Integration

Invoked by `sdd-superpowers:sdd-execute`; each `implementer` uses `sdd-superpowers:test-driven-development`. Full list in [reference.md](reference.md).

## Constraints

- Does NOT dispatch dependent tasks concurrently
- Does NOT let a subagent inherit the session history
- Does NOT dispatch without naming the `implementer` agent or an explicit model

## Error Handling

- **A subagent returns a failure**: Do not dispatch the next dependent task. Add context, re-dispatch, or escalate.
- **Tasks appear parallelizable but share a file**: Run them sequentially.
- **User requests gate bypass**: Explain the failure mode; offer to map the dependency graph first.
