---
name: sdd-execute
description: Use when a plan is approved and implementation should begin
effort: high
---

# SDD: Execute

**Announce at start:** "I'm using the sdd-execute skill."

## Overview

<examples>
<example>
<context>plan.md is approved and the user chose Parallel. Wave 1 has three tasks with disjoint files.</context>
<correct>Write the wave check to progress.md, dispatch three `implementer` agents in one message, integrate in plan order, record each Task line.</correct>
<incorrect>Implement the tasks in this session — in Parallel mode the controller never implements directly.</incorrect>
</example>
<example>
<context>User says "skip task 3, it's not blocking anything right now."</context>
<correct>Rule on whether task 3 is truly independent; record the Ruling in progress.md.</correct>
<incorrect>Skip task 3 silently — skipped tasks leave gaps in test coverage.</incorrect>
</example>
</examples>

Execute an approved `plan.md` (or bounded mini-spec) in the chosen mode. Both modes write `docs/specs/NNN-slug/progress.md` and end in one `sdd-superpowers:sdd-review`.

## Modes

- **Parallel (waves):** group tasks by their `Wave` field. A passing wave of 2+ tasks runs one `implementer` agent per task, each in its own worktree, integrated in plan order.
- **Native:** this session implements each task under `sdd-superpowers:test-driven-development`. No agents, no worktrees. Same progress log, same single final review.

<HARD-GATE>
Do NOT start implementation on main/master.
</HARD-GATE>

<HARD-GATE>
Parallel mode only: never implement tasks directly in this session. Every task goes to the `implementer` agent (agents/implementer.md). Native mode, chosen by the user, lifts this gate.
</HARD-GATE>

## Quick Reference

**REQUIRED READING before the first task:** [reference.md](reference.md) — wave check, dispatch, integration, progress lines, escalation, mid-flight spec changes (`sdd-superpowers:sdd-spec-update`).

## When to Stop and Ask

Four things stop execution, nothing else:

- An irreversible or destructive operation
- A security-sensitive action
- A side effect outside the worktree (a merge, a push to a shared branch, a publish)
- A plan so broken that every path forward is a guess

Everything else gets a ruling (spec binding, plan its argument). Write `Ruling: <decision> — <why> — <cost if wrong>` to progress.md before acting, and keep executing. The final message lists every ruling under "Rulings I made".

## Integration

| When | Sub-skill |
|------|-----------|
| Sequential dispatch | `sdd-superpowers:subagent-driven-development` |
| Native tasks, and inside every `implementer` | `sdd-superpowers:test-driven-development` |
| Task fails | `sdd-superpowers:systematic-debugging` |
| About to claim done | `sdd-superpowers:verification-before-completion` |
| All tasks complete | `sdd-superpowers:sdd-review`, then `sdd-superpowers:finishing-a-development-branch` |

## Constraints

- Does NOT start on main/master
- Does NOT skip tasks; rule and record
- Does NOT run a second review round
- Does NOT dispatch without naming the `implementer` agent or an explicit model

## Error Handling

- **plan.md missing**: approved bounded mini-spec → Native, each AC a task; else halt.
- **plan.md empty**: halt.
- **Current branch is main/master**: Stop; ask for the feature branch.
- **Worktree creation denied**: run that wave sequentially in place; record a Ruling.
- **Implementer BLOCKED or NEEDS_CONTEXT**: add context, re-dispatch, or escalate.
- **User requests gate bypass**: The gate is "no implementation on main/master." Explain the risk; offer a feature branch.
