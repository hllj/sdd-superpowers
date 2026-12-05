---
name: finishing-a-development-branch
description: Use when implementation is complete, all tests pass, and a decision is needed on how to integrate the work
model: sonnet
effort: high
---

# Finishing a Development Branch

## Steps

1. Run the full test suite. If anything fails, stop and fix it before offering options.
2. Detect the base branch as in [options.md](references/options.md).
3. Ask one chat question with the 3 options in [options.md](references/options.md).
4. For option 1 (merge) or 2 (PR) only: run `sdd progress add <spec-dir> "Phase: finish — complete — <date>"` and commit it on the feature branch, so the merge or PR carries it. Keep writes nothing.
5. For option 1 or 2 only: run `sdd evidence-check <spec-dir> --ref HEAD`. If it fails, name the reason in plain language, then invoke `sdd-superpowers:sdd-review`: with an `evidence.md`, redo verification and sign-off without dispatching a second reviewer.
6. Execute the choice, then clean up as options.md describes.
7. Invoke `sdd-superpowers:session-wrap`.

## Gates

- Tests pass before any option is offered.
- evidence-check passes before a merge or PR; Keep needs no evidence.
- Offer exactly 3 options; discard only on explicit user request, confirmed by typing `discard`.
- Never force-push; never force-remove a worktree.

## References

- [options.md](references/options.md): read for the options, base branch detection, worktree cleanup and the finish progress line.
