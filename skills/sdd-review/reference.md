# SDD Review: Full Procedure Reference

> The single final review procedure. See [SKILL.md](SKILL.md) for the summary.

## Step 0: Load Steering Context

Scan `.claude/memory/steering/` for `.md` files whose `loaded-by` frontmatter includes `sdd-review`. Read each matched file and incorporate its content as context before producing any user-facing output. Loading is silent — no announcement to the user.

If `.claude/memory/steering/` does not exist, or no files contain `sdd-review` in `loaded-by`, proceed without change.

Rescan on every invocation — custom files added after init are discovered automatically.

## Step 1: Build the Review Package

1. Find the merge base: `git merge-base <base-branch> HEAD`.
2. Read `coverage-command`, `coverage-format`, and `branch-threshold` from `.claude/memory/steering/test-strategy.md` (`branch-threshold` defaults to 90).
3. Run `${CLAUDE_PLUGIN_ROOT}/scripts/review-package.sh <spec-dir> <merge-base> HEAD [coverage-file]`. It prints the package path.
4. Ad hoc review with no spec: pass the diff only; skip the AC matrix.

## Step 2: Dispatch the Reviewer

Dispatch exactly one `code-reviewer` agent (opus) with the package path. The reviewer re-runs the test and coverage commands itself; do not hand it your output.

Its report contains:

1. an AC to test matrix with `file:line`;
2. contract-drift findings;
3. quality findings graded Critical, Important, or Minor;
4. a verdict for each Review Focus entry;
5. a "Declined to judge" list;
6. the test and coverage commands it ran, with their output.

Behaviour the spec does not mention is graded by what a reasonable user would expect. Spec silence alone does not make a crash Minor.

When `coverage-format` is `unsupported`, the reviewer enumerates every changed branch by hand and maps each to a test or a Ruling.

When `coverage-command` is missing from steering, coverage is FAIL: ask the user to declare it. Evidence stays FAIL.

## Step 3: Single Fix Pass

1. For each Critical or Important finding, write a test that fails first, then fix, then confirm it passes. Progress line: `Fix: <finding-id> — <what> — <test result>`, where the test result is RED→GREEN.
2. Run the full suite; it must be green after the pass.
3. Each Minor finding: `Finding: <summary> — deferred`. Minors never enter the fix pass.
4. A Critical or Important finding you decide not to fix: `Ruling: <finding> — <reason>`.
5. No re-review and no second fix pass. The review ends here.

## Step 4: Write evidence.md

1. Copy [evidence-template.md](evidence-template.md) to `docs/specs/<NNN>-<slug>/evidence.md` (status starts as FAIL).
2. After the fix pass, re-run the test and coverage commands and record fresh output, with the current SHA.
3. Fill every section: Acceptance Criteria, Diff Branch Coverage, Uncovered Branches, Rulings, Deferred Minors.
4. Show the user the Rulings and Deferred Minors lists and ask for explicit approval. Record it under User Approval.

## Step 5: PASS Rule

PASS requires all three:

1. coverage at or above `branch-threshold` (default 90; a ruling cannot satisfy the threshold) or, for `unsupported`, all enumerated branches resolved;
2. every uncovered branch has a test or a ruling;
3. explicit user approval of the Rulings and Deferred Minors lists.

Set `**Status:** PASS` only after approval. Otherwise leave FAIL and name what is missing.

## Step 6: Handoff

If PASS: "Review complete, evidence.md is PASS. Use `sdd-superpowers:finishing-a-development-branch`."

If FAIL: state which of the three conditions is unmet. Do not re-run the review.

## Review Quality Standards

- Cite the spec section and code `file:line` for every issue.
- Report facts, not opinions; grade by reasonable user expectation.
- Evidence outputs come from runs made in this session, never from memory.

## Common Failures

| Claim | Requires | Not Sufficient |
|-------|----------|----------------|
| "All ACs covered" | Test for each AC confirmed passing | Assuming coverage from test count |
| "Coverage met" | Fresh coverage output vs threshold | A ruling or an old run |
| "Review passed" | User approval recorded | Reviewer verdict alone |

### Progress lines

Append these to `docs/specs/<NNN>-<slug>/progress.md` (controller only):

1. On entry, unless a `started` line for review is already the latest phase line: `Phase: review — started — <date>`
2. For each Critical or Important finding fixed in the Single Fix Pass: `Fix: <finding-id> — <what> — <test result>`
3. For each Minor finding deferred: `Finding: <summary> — deferred`
4. After evidence.md is written, PASS or FAIL: `Phase: review — complete — <date> — evidence <PASS|FAIL>`
