---
name: sdd-execute
description: Use when a plan is approved and implementation should begin
effort: high
---

# SDD: Execute

## Steps

1. Run `sdd steering sdd-execute` and read it silently.
2. Check the current branch; stop on main/master. Run the suite; stop if the baseline fails.
3. Read `plan.md` and `spec.md`. No plan but an approved bounded spec: Native, each AC a task. Otherwise halt.
4. Append `Phase: execute — started`.
5. Take the mode from the plan's `Ruling:` line. Follow parallel.md or native.md.
6. After each task, write its `Task` line. On failure use `sdd-superpowers:systematic-debugging`, and escalate per [dispatch.md](references/dispatch.md).
7. When all tasks pass, run `sdd-superpowers:verification-before-completion`, then append `Phase: execute — complete`.
8. Run `sdd-superpowers:sdd-review` once; it hands on to `sdd-superpowers:finishing-a-development-branch`.
9. End the final message with "Rulings I made": every `Ruling:` line, in log order.

## Gates

- Never execute on main/master. Parallel mode never implements in this session; every task goes to `implementer`.
- Stop for the user only on: an irreversible or destructive operation, a security-sensitive action, a side effect outside the worktree, a plan so broken every path is a guess, or a MAJOR spec change. Anything else gets a `Ruling:` before acting.
- Never skip a task; rule instead.
- `execute — complete` only after verification passes.
- One review, no per-task or per-wave reviews.
- Commits follow [git.md](references/git.md); never `git add -A`.

## References

- [references/parallel.md](references/parallel.md): Parallel mode; wave check, worktrees, integration, Progress lines.
- [references/native.md](references/native.md): Native mode steps.
- [references/dispatch.md](references/dispatch.md): before any dispatch; the shape, status handling, escalation.
- [references/git.md](references/git.md): before the first commit; convention, staging, worktree setup.
