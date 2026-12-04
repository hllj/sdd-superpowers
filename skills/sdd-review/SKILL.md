---
name: sdd-review
description: Use when implementation claims to be complete and needs a final review before merge, or when the user asks directly for a code review of a branch, diff, or recent changes
---

# SDD: Review

**Announce at start:** "I'm using the sdd-review skill to run the single final review."

## Overview

<examples>
<example>
<context>All plan tasks are committed and the user says "I think we're done."</context>
<correct>Run `review-package.sh`, dispatch one `code-reviewer` agent, run one fix pass, then write evidence.md and ask the user to approve Rulings and Deferred Minors.</correct>
<incorrect>Accept the task checklist as proof — checked tasks show work was attempted, not that every acceptance criterion and changed branch has a test.</incorrect>
</example>
<example>
<context>The user says "review my code" on a branch with no spec.</context>
<correct>Run the same package-and-review procedure against the merge base; skip the AC matrix and report quality findings.</correct>
<incorrect>Refuse because no spec exists — ad hoc reviews are in scope.</incorrect>
</example>
</examples>

One review, one fix pass, then evidence. No re-review.

## Procedure

1. Build the package: `${CLAUDE_PLUGIN_ROOT}/scripts/review-package.sh <spec-dir> <merge-base> HEAD [coverage-file]`.
2. Dispatch exactly one `code-reviewer` agent (opus) with the package path. It re-runs test and coverage commands itself.
3. Triage findings: Critical/Important go to one fix pass, each fix proven by a test that fails first (`RED→GREEN`). Minor findings are recorded as `minor (deferred)`.
4. Re-run the test and coverage commands, then write `evidence.md` from [evidence-template.md](evidence-template.md).
5. Ask the user to approve the Rulings and Deferred Minors lists.

Behaviour the spec does not mention is graded by what a reasonable user would expect.

**PASS** requires all three: coverage at or above `branch-threshold` (default 90; a ruling cannot satisfy the threshold); every uncovered branch has a test or ruling; explicit user approval of the Rulings and Deferred Minors lists. Set PASS only after approval.

`coverage-format: unsupported` means the reviewer enumerates every changed branch by hand and maps each to a test or a Ruling.

**REQUIRED READING:** [reference.md](reference.md) for progress lines, report contents, and the evidence procedure.

## Integration

| When | Sub-skill |
|------|-----------|
| Before claiming review complete | `sdd-superpowers:verification-before-completion` |
| Fixing findings | `sdd-superpowers:receiving-code-review` |

## Constraints

- Does NOT dispatch a second review or run a second fix pass
- Does NOT set `**Status:** PASS` before user approval
- Does NOT let a ruling satisfy the coverage threshold

## Error Handling

- **No spec.md exists**: Run as an ad hoc code review; no evidence.md PASS is possible.
- **Coverage command fails**: Record the failure in evidence.md; status stays FAIL.
- **User requests gate bypass**: Explain that finish refuses to integrate without PASS evidence. Offer to review one story at a time.
