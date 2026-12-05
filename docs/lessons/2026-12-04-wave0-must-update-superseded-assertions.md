---
date: 2026-12-04
spec: "031"
tags: [plan, wave-0, tests, parallel-execution]
---

# Lesson: Wave 0 must update existing assertions the feature's new wording supersedes

## Context

Feature 031 renamed `ledger.md` to `progress.md`. It also replaced the `Final: fixed …` / `Final: minor (deferred)` lines and bumped the version to 5.0.0. Wave 0 updated the two `ledger` assertions the plan named, but no others.

## What happened

Two pre-existing assertions from feature 030 went red when parallel tasks changed the text they checked:

- T4 broke AC-6.7 and AC-6.8 in `test_pipeline_contracts.sh`, which still expected the old `Final:` wording.
- T10 broke AC-12.5, which expected version 4.0.0.

Neither task owned that test file. One needed a second commit sent back to the implementer, and the other was accepted by Ruling as out-of-file-list work. Both cost extra round trips during integration.

## What to do next time

When planning, grep `tests/` for every string the feature renames, replaces, or bumps. That includes old line formats, version numbers, and artifact names. Assign each matching assertion to T0, so it is rewritten to the new form in Wave 0.

## Signals to watch for

- A spec that renames an artifact or replaces a documented line format.
- Any version bump.
- An implementer reporting a red pre-existing assertion in a test file it does not own.
