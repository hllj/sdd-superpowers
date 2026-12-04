---
name: evidence-template
description: Template for docs/specs/NNN-slug/evidence.md, written by sdd-review and checked by finishing-a-development-branch
---

# Evidence: <Feature>

**Status:** FAIL

## Acceptance Criteria

| AC | Test (file:line) | Command | Output excerpt | SHA |
|----|------------------|---------|----------------|-----|
| AC-1.1 | `tests/path/test.sh:42` | `<command>` | `<excerpt>` | `<sha>` |

## Diff Branch Coverage

- Coverage command: `<command>` (or `unsupported`)
- Threshold: `<branch-threshold>`
- Result: `<percent>` — `<output excerpt>`

## Uncovered Branches

| Branch (file:line) | Test or Ruling |
|--------------------|----------------|

## Rulings

- `Ruling:` <finding or branch> — <reason it is not fixed>

## Deferred Minors

- `Final: minor (deferred):` <summary>

## User Approval

- Approved by: <name>
- Date: <date>
- Lists approved: Rulings, Deferred Minors
