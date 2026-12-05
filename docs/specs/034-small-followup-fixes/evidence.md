# Evidence: Small Follow-up Fixes

**Status:** PASS
**SHA:** e8e3afb272599b8a02ac8bcc7c8438ba9575ab01

## Acceptance Criteria

| AC | Test (file:line) | Command | Output excerpt | SHA |
|----|------------------|---------|----------------|-----|
| AC-1.1 | `tests/test_structure.sh:384` | `bash tests/hooks/run_all.sh` | PASS: 034 AC-1.1 (2 assertions) | `e8e3afb` |
| AC-1.2 | `tests/cli/test_sdd_review_package.sh:115` | `bash tests/hooks/run_all.sh` | PASS: 034 AC-1.2: usage names the dash form | `e8e3afb` |
| AC-1.3 | `tests/test_structure.sh:387` | `bash tests/hooks/run_all.sh` | PASS: 034 AC-1.3 (2 assertions) | `e8e3afb` |
| AC-1.4 | `tests/hooks/test_stop.sh:111, tests/cli/test_sdd_new.sh:106` | `bash tests/hooks/run_all.sh` | checked by reading, no test: comment and no-op branch fixed | `e8e3afb` |
| AC-2.1 | `tests/hooks/test_stop.sh:166` | `bash tests/hooks/run_all.sh` | PASS: 034 AC-2.1: no session_id: Stop prints nothing | `e8e3afb` |
| AC-2.2 | `tests/hooks/test_post_skill_integration_check.sh:142` | `bash tests/hooks/run_all.sh` | PASS: after session-wrap / sdd-superpowers:session-wrap | `e8e3afb` |
| AC-2.3 | `tests/hooks/test_post_skill_integration_check.sh:145` | `bash tests/hooks/run_all.sh` | PASS: after another skill: reminder sent | `e8e3afb` |
| AC-2.4 | `tests/hooks/test_post_skill_integration_check.sh:147` | `bash tests/hooks/run_all.sh` | PASS: non-SDD project: no marker | `e8e3afb` |

Full suite: 22 files passed, 0 failed. Live check on Claude Code: after `session-wrap` ran through the Skill tool no reminder appeared; without it the reminder reached the agent.

## Diff Branch Coverage

- Coverage command: `unsupported` (branches enumerated by the reviewer)
- Threshold: `90`
- Result: `100%` — 15 of 15 changed branches tested at `e8e3afb` (10 of 15 at review, before the added tests)

## Uncovered Branches

| Branch (file:line) | Test or Ruling |
|--------------------|----------------|
| none | |

## Rulings

- `Ruling:` skip the Explore dispatch — the files were already read in this session — cost if wrong: a missed related place
- `Ruling:` bin/sdd passes review-package arguments straight to the library — its own check hid the detailed usage line — cost if wrong: the general usage line no longer shows on a bad count
- `Ruling:` raise the untested changed branches to Important and add tests — coverage was below the threshold — cost if wrong: a few extra test cases

## Deferred Minors

- `Finding:` roadmap memory still numbers sdd-retro as 034, which this feature took — deferred
- `Finding:` the AC-1.2 test rebuilds the sdd path that SCRIPT already holds — deferred

## User Approval

- Approved by: hllj
- Date: 2026-12-05
- Lists approved: Rulings, Deferred Minors
