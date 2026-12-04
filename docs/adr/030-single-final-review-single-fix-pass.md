# ADR-030-single-final-review-single-fix-pass: Single Opus Final Review and Single Fix Pass

**Status:** Accepted
**Date:** 2026-12-04
**Feature:** 030-lean-parallel-evidence-pipeline

## Context

Spec 026 established one `sdd-review` Mode B after execution, followed by an automatic follow-up loop (derive fixes → re-dispatch → re-review) until SPEC-ALIGNED, escalating when the same AC is unresolved in 2 of the last 3 rounds. `requesting-code-review` and the `code-reviewer` agent (`model: inherit`) exist separately. Superpowers 6.4.1 found re-review fix waves can cost more than all tasks combined and moved to one fix pass verified by TDD.

## Options Considered

### Option A: Keep the 026 follow-up loop

**Pros:** Re-review catches regressions from fixes.
**Cons:** Unbounded cost in practice; each round rebuilds context; duplicates what the full suite already proves.

### Option B: One fix pass + one scoped re-review

**Pros:** Fresh eyes on the fix diff.
**Cons:** Extra Opus dispatch per feature for diffs already covered by RED→GREEN tests.

### Option C: One Opus review, one TDD-verified fix pass, no re-review (chosen)

`sdd-review` (absorbing Mode B and `requesting-code-review`) packages the branch with `scripts/review-package.sh` and dispatches `code-reviewer` on Opus. Critical/Important findings enter one fix pass — each with a test that fails first, then the full suite; the controller then re-runs the test and coverage commands and records fresh output in `evidence.md`. Minor findings are recorded as deferred. Findings not fixed become `Ruling:` lines surfaced to the user.

**Pros:** Bounded cost; every fix carries its own proof; decisions stay visible through the rulings list.
**Cons:** A fix that introduces a defect outside its test's reach is caught only by the full suite and coverage gate, not a reviewer.

## Decision

**We chose Option C** because the PRD targets lower model cost and trustworthy "done": TDD plus the diff branch coverage gate re-checks the fix diff mechanically, which makes a second review redundant.

## Consequences

- Supersedes spec 026's follow-up loop and its 2-of-3 escalation rule.
- `sdd-review` Mode A is removed (replaced by `spec-challenger` in `sdd-specify`); `requesting-code-review` is removed; ad hoc "review my code" requests route to `sdd-review`.
- `code-reviewer` changes from `model: inherit` to `model: opus`.
