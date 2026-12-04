---
name: reference-worktree-agent-write-scope
description: A worktree-isolated agent (isolation "worktree") can write only inside its own worktree; paths handed to implementers must be worktree-relative
metadata:
  type: reference
---

- Claude Code confines an `isolation: "worktree"` agent to `.claude/worktrees/agent-<id>/`. A Write to the main checkout fails with "This agent is isolated in the worktree … Edit the worktree".
- Reads outside the worktree still work, so absolute brief paths are fine.

**Why:** in 032 coverage run C6, implementers could not write `<main-root>/.sdd/<spec>/reports/<task>.md`. Spec 032 1.1.0 changed `sdd brief` to print the report path relative to the implementer's working root.

**How to apply:** any output path given to an isolated agent must be relative to its worktree. The controller reads it from `<worktree>/<path>` and deletes it before running `git worktree remove` (never `--force`).
