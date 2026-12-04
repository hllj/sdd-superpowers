---
name: sdd-review
description: Use when implementation claims to be complete and needs a final review before merge, or when the user asks directly for a code review of a branch, diff, or recent changes
---

# SDD: Review

## Steps

1. Find the merge base against the base branch. Read `coverage-command`, `coverage-format` and `branch-threshold` (default 90) from the test-strategy steering file.
2. Run `sdd review-package <spec-dir> <merge-base> HEAD [coverage-file]`. With no spec, pass the diff only and skip the AC matrix.
3. Dispatch one `code-reviewer` agent with the package path.
4. Triage findings and run the single fix pass: read [fix-pass.md](references/fix-pass.md).
5. Re-run the test and coverage commands. Copy [evidence.md](templates/evidence.md) to the spec directory and fill it from fresh output.
6. Ask the user one chat question to sign off the Rulings and Deferred Minors, with options approve or change.
7. After approval set `**Status:** PASS`, append the progress lines from [review.md](references/review.md), commit `evidence.md` together with `progress.md` (name the files, never `git add -A`) so finishing's `--ref HEAD` sees it, and hand off to `sdd-superpowers:finishing-a-development-branch`.

## Gates

- One review, one fix pass: never dispatch a second reviewer or run a second fix pass.
- PASS needs all three: coverage at or above `branch-threshold` (a Ruling cannot satisfy it), every uncovered branch has a test or Ruling, and explicit user approval of both lists.
- Set PASS only after approval; otherwise leave FAIL and name what is missing.
- Behaviour the spec omits is graded by what a reasonable user would expect.
- Missing `coverage-command`: coverage is FAIL; ask the user to declare it.

## References

- [review.md](references/review.md): read for the reviewer's report contents, the unsupported-coverage case and progress lines.
- [fix-pass.md](references/fix-pass.md): read when triaging and fixing findings.
- [evidence.md](templates/evidence.md): the evidence file to copy and fill.
