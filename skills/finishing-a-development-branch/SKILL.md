---
name: finishing-a-development-branch
description: Use when implementation is complete, all tests pass, and a decision is needed on how to integrate the work
model: sonnet
effort: high
---

# Finishing a Development Branch

## Overview

<examples>
<example>
<context>All tasks in plan.md are recorded complete in the ledger but the test suite has two failing tests.</context>
<correct>Halt. Fix the failing tests before presenting integration options — a branch with failing tests is not complete.</correct>
<incorrect>Present the integration options anyway and let the user decide — failing tests are a blocker, not a trade-off.</incorrect>
</example>
</examples>

Verify tests, prepare a merge commit message, present integration options: merge locally, create PR, or keep. Discard happens only on explicit request.

**Core principle:** Verify tests → Prepare message → Present options → Execute choice → Clean up.

## When to Use

- After `sdd-superpowers:sdd-review` has written `evidence.md` with `**Status:** PASS` and all tasks are complete
- All tests passing on the feature branch
- **NOT** before tests pass — fix failures first
- **NOT** before `sdd-superpowers:sdd-review` in the SDD workflow

## Quick Reference

| Step | Action |
|------|--------|
| 0 | Features numbered 030 or higher: check `evidence.md` (see Evidence Gate) |
| 1 | Verify tests pass (`npm test` / `pytest` / etc.) |
| 2 | Determine base branch |
| 2.5 | Invoke `sdd-superpowers:using-git` — Merge Commit Message |
| 3 | Present exactly 3 options |
| 4 | Execute chosen option |
| 5 | Cleanup worktree (only if one was used) |
| 6 | Invoke `sdd-superpowers:session-wrap` quick mode |

**The options (present verbatim):**

```
Implementation complete. What would you like to do?

1. Merge back to <base-branch> locally
2. Push and create a Pull Request
3. Keep the branch as-is (I'll handle it later)

Which option?
```

**Discard happens only on explicit request**, never as a menu item; typed-confirmation flow is in [reference.md](reference.md).

## Evidence Gate

For features numbered 030 or higher, refuse every integration option (local merge and PR) unless `docs/specs/NNN-slug/evidence.md` has `**Status:** PASS`. Name the missing evidence: no evidence.md, Status FAIL, or no recorded user approval. Run `sdd-superpowers:sdd-review` to produce it.

The local `git merge` is also enforced by the `pre-bash-merge-evidence-gate` hook; remote merges rely on this check.

## Common Mistakes

See Common Mistakes in [reference.md](reference.md). Never force-push or force-remove a worktree without explicit request.

**REQUIRED READING before proceeding:** [reference.md](reference.md) — per-option commands and worktree cleanup detail.

## Constraints

- Does NOT present integration options while tests are failing
- Does NOT integrate a feature numbered 030 or higher without a PASS `evidence.md`
- Does NOT claim merge-ready without running the full test suite

## Error Handling

- **evidence.md missing or not PASS (feature 030+)**: Halt. Name the missing evidence and invoke `sdd-superpowers:sdd-review`.
- **Tests are failing**: Halt. Fix failing tests before choosing an integration option.
- **No test suite exists**: Document what was manually verified before presenting options.
- **User requests gate bypass**: Tests must pass before integration. Offer to fix failures first.
