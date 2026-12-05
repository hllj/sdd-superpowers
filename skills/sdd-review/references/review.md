# Review Reference

## Reviewer report

The `code-reviewer` report holds:

1. an AC to test matrix with `file:line`;
2. contract-drift findings;
3. findings graded Critical, Important or Minor;
4. a verdict per Review Focus entry;
5. a "Declined to judge" list;
6. the commands it ran, with output.

When `coverage-format` is `unsupported`, the reviewer enumerates every changed branch by hand and maps each to a test or a Ruling. Coverage is tested branches divided by enumerated branches, and the unsupported case must still meet `branch-threshold`: a Ruling records an uncovered branch but never counts toward coverage.

## Evidence

- Record fresh command output, never remembered output.
- Set `**SHA:**` to the full SHA of the reviewed code (`git rev-parse HEAD` after the fix pass is committed). A later change outside the spec directory, `docs/lessons/` or `.claude/memory/` voids PASS.
- Fill Acceptance Criteria, Diff Branch Coverage, Uncovered Branches, Rulings, Deferred Minors and User Approval.
- A failing coverage command stays FAIL and is recorded.
- With no spec there is no PASS evidence: report quality findings only.

## Chat sign-off

Summarise the Rulings and Deferred Minors in plain language, then ask one question with options: approve both lists, or change something. Record the answer under User Approval.

### Progress lines

Append each with `sdd progress add <spec-dir> "<line>"` (controller only):

1. On entry: `Phase: review — started — <date>`
2. Per fixed finding: `Fix: <finding-id> — <what> — <test result>`
3. Per Critical or Important finding left unfixed: `Ruling: <finding> — <why not fixed> — <cost if wrong>`
4. Per deferred Minor: `Finding: <summary> — deferred`
5. After evidence is written: `Phase: review — complete — <date> — evidence <PASS|FAIL>`
