---
name: sdd-plan
description: Use when a feature spec exists and needs to become a technical implementation plan
model: opus
effort: high
---

# SDD: Plan

## Steps

1. Run `sdd steering sdd-plan` and read its output silently.
2. Read `spec.md` and any linked ADRs. If the spec is unapproved or has open `NEEDS CLARIFICATION` items, go to `sdd-superpowers:sdd-specify`.
3. Append the plan `started` line (Progress lines in [process.md](references/process.md)).
4. Draft from [plan.md](templates/plan.md): every FR becomes a task. Apply the checks and self-review in process.md.
5. Save `docs/specs/NNN-slug/plan.md` at once, with no plan mode.
6. Run `sdd lint plan` and fix each violation it names.
7. Choose the mode per process.md and append it as a `Ruling:` line.
8. Post a summary of at most 10 lines: waves, task count, mode with a one-sentence reason.
9. Append the `complete` line and continue to `sdd-superpowers:sdd-execute`, unless the user interrupts.

## Gates

- No plan without a user-approved spec and zero `NEEDS CLARIFICATION` items.
- Every task has Files, Interfaces (exact signatures), Test cases, Implements, Depends on, Wave.
- Code only in Wave 0; later tasks hold contracts, never implementation or test code.
- Tasks share a wave only if their files are disjoint and they consume only interfaces from an earlier wave.
- Review Focus: at most 5 entries, each pinned by a named test case.
- Save and move on; the mode is a Ruling, not a question.

## References

- [references/process.md](references/process.md): read before drafting; checks, self-review, mode choice, Progress lines.
- [templates/plan.md](templates/plan.md): the structure to copy.
