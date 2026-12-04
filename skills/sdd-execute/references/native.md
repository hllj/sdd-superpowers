# Native Mode

This session implements the plan itself. No agents and no worktrees.

1. Take tasks in plan order, Wave 0 first.
2. Implement each task under `sdd-superpowers:test-driven-development`, with the full suite green before moving on.
3. Commit per [git.md](git.md), with the task heading in the message.
4. Append the `Task` line using the template in Progress lines of [parallel.md](parallel.md).
5. Rule on ambiguity and plan defects as in SKILL.md. A failed task goes to `sdd-superpowers:systematic-debugging`.

With a bounded mini-spec and no plan, each acceptance criterion is one task, in order.

The final verification, the single review and the "Rulings I made" list are the same as in Parallel mode.
