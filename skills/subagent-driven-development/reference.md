# Subagent-Driven-Development: Reference

## Pre-Dispatch Conflict Scan

Before the first dispatch, scan `plan.md` once and record it in TodoWrite:

- Tasks that contradict each other or the plan's Global Constraints.
- One entry per pair of tasks sharing a file or interface.

If the scan is clean, proceed. If it finds a conflict, rule on it (spec binding, plan is its argument) and record `Ruling:` in progress.md before Task 1.

## Model Selection

Every dispatch names the `implementer` agent, which pins its model in its definition. Never leave the model to inheritance. To escalate after a task's second failure, re-dispatch the same `implementer` with a dispatch-time `model: opus` override.

## Model Selection

Every dispatch names the `implementer` agent, which pins its model in its definition. Never leave the model to inheritance. To escalate after a task's second failure, re-dispatch the same `implementer` with a dispatch-time `model: opus` override.

## Integration

- **Invoked by:** `sdd-superpowers:sdd-execute`
- **Each `implementer` uses:** `sdd-superpowers:test-driven-development`
- **Commits:** `sdd-superpowers:using-git`
- **Upstream:** `sdd-superpowers:sdd-plan` creates `plan.md`
- **Downstream (owned by the caller):** `sdd-superpowers:sdd-review`, then `sdd-superpowers:finishing-a-development-branch`
