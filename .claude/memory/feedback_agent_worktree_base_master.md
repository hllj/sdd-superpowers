---
name: feedback-agent-worktree-base-master
description: Agent isolation worktree starts from the default branch (master), not the feature HEAD — implementer must git reset --hard <base-sha> first
metadata:
  type: feedback
---

A subagent dispatched with Agent `isolation: "worktree"` gets a fresh worktree on an empty `worktree-agent-*` branch. That branch is created from the default branch (master), not from the controller's current feature HEAD. In feature 030, task T3 reported BLOCKED because its worktree had none of the Wave 0 tests.

**Why:** without alignment, the implementer works against stale code. Its tests are missing and its commits won't cherry-pick cleanly onto the feature branch.

**How to apply:**
1. Every parallel dispatch carries the base SHA (`git rev-parse HEAD`, recorded before dispatch).
2. The implementer's step 0/1 is `git reset --hard <base-sha>` on its own empty task branch. This is already in `agents/implementer.md` and `skills/sdd-execute/reference.md`.
3. If the reset is refused, the implementer reports BLOCKED, and the controller either re-dispatches or runs the task in place with a `Ruling:`.
4. Task branches stay checked out in their worktrees, so integrate by cherry-pick instead of rebasing the branch.
