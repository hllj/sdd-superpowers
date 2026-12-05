---
name: evidence
description: Template for docs/specs/NNN-slug/evidence.md, written by sdd-review and checked before merge
---

# Evidence: <Feature>

**Status:** FAIL
**SHA:** <reviewed commit>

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

- `Ruling:` <decision> — <why> — <cost if wrong>

## Deferred Minors

- `Finding:` <summary> — deferred

## User Approval

- Approved by: <name>
- Date: <date>
- Lists approved: Rulings, Deferred Minors
