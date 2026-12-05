---
name: evidence
description: Evidence for feature 033, checked before merge
---

# Evidence: Process Gate Fixes

**Status:** PASS
**SHA:** 0ba6b60b4b9ca791a66b27c4e38acb2c0c9e62e2

## Acceptance Criteria

| AC | Test (file:line) | Command | Output excerpt | SHA |
|----|------------------|---------|----------------|-----|
| AC-1.1 | `test_stop.sh:59` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-1.2 | `test_stop.sh:66` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-1.3 | `test_stop.sh:70` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-1.4 | `test_stop.sh:63` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-2.1 | `test_pre_write_plan_gate.sh:44` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-2.2 | `test_pre_write_plan_gate.sh:46` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-2.3 | `tests/cli/test_sdd_new.sh:62` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-2.4 | `tests/cli/test_sdd_new.sh:67` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-3.1 | `test_structure.sh:368` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-3.2 | `tests/cli/test_sdd_review_package.sh:45` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-3.3 | `test_structure.sh:369` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-3.4 | `test_structure.sh:371` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |
| AC-3.5 | `test_structure.sh:373` | `bash tests/hooks/run_all.sh` | 22 files passed, 0 failed | `0ba6b60` |

## Diff Branch Coverage

- Coverage command: `unsupported` (branches enumerated by the reviewer)
- Threshold: `90`
- Result: `94.4%` — 17 of 18 changed branches tested at `ea85998`; the later fix changes prose and tests only

## Uncovered Branches

| Branch (file:line) | Test or Ruling |
|--------------------|----------------|
| `scripts/hooks/stop.sh:42` (`touch` fails) | Ruling: only swallows an unwritable TMPDIR |

## Rulings

- `Ruling:` skip the Explore dispatch in specify — files already read — a missed caller surfaces at review
- `Ruling:` raise review M1 and M2 to Important and fix them — this branch introduced both — two small prose edits
- `Ruling:` leave the `touch`-failure branch untested — unwritable TMPDIR only — the reminder repeats there
- `Ruling:` keep the minimum Claude Code version — verified only on 2.1.327 — older versions may reject the Stop output

## Deferred Minors

- `Finding:` M3 root CLAUDE.md still describes the old plan gate and Stop reminder — deferred
- `Finding:` M4 review-package usage text omits the dash form — deferred
- `Finding:` M5 empty session id shares one reminded file — deferred
- `Finding:` M6 stale systemMessage comment in test_stop — deferred
- `Finding:` M7 a no-op branch line in test_sdd_new — deferred
- `Finding:` M8 execute spec commit fails when nothing is uncommitted — deferred

## User Approval

- Approved by: hllj
- Date: 2026-12-05
- Lists approved: Rulings, Deferred Minors
