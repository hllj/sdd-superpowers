# ADR-030-evidence-and-diff-branch-coverage-gate: Evidence File and Diff Branch Coverage Gate

**Status:** Accepted
**Date:** 2026-12-04
**Feature:** 030-lean-parallel-evidence-pipeline

## Context

"Done" claims are currently backed by a coverage matrix mapping ACs to tests and a test run. Nothing measures whether the branches introduced by the diff are exercised, and nothing durable records the proof. The PRD requires that completion be provable and that a merge be blocked without proof. The plugin is used across stacks (C/C++, Python, JS/TS, Bash, Go), each with different coverage tooling — and some (Bash, Go) have no real branch coverage.

## Options Considered

### Option A: Built-in parsers for selected stacks

**Pros:** Plugin computes diff coverage itself, consistent output.
**Cons:** Maintaining parsers for every format; unsupported stacks get nothing.

### Option B: Steering-declared command + evidence file + enforced gate (chosen)

`steering/test-strategy.md` declares `coverage-command`, `coverage-format` (lcov | cobertura | gcovr-json | unsupported) and `branch-threshold` (default 90). `sdd-init` suggests a command for the detected stack. The final reviewer runs it, computes branch coverage on changed lines, and writes `docs/specs/NNN/evidence.md`: per-AC test + command + output excerpt + SHA, the diff branch coverage table, each uncovered branch with a test or a `Ruling:` line, Rulings and Deferred minors lists, and `Status: PASS|FAIL`. After the fix pass the controller re-runs both commands and records fresh output. PASS requires coverage ≥ threshold (or, for `unsupported`, every reviewer-enumerated branch resolved), every uncovered branch resolved by a test or ruling, and explicit user approval of the rulings — a ruling cannot carry coverage below the threshold. `finishing-a-development-branch` refuses any integration option unless `Status: PASS`; a `PreToolUse` hook on Bash denies `git merge <source>` into main/master when the source branch's `NNN-` prefix maps to a spec ≥030 whose `evidence.md` is missing or not PASS (unprefixed branches and specs ≤029 pass through).

**Pros:** Stack-agnostic; proof is a reviewable, committed artifact; Principle 4 (gates enforced unconditionally) is backed by a hook, not prose alone.
**Cons:** Diff-line mapping depends on the reviewer reading the declared format; `unsupported` stacks fall back to reviewer-enumerated branches (weaker).

### Option C: Reviewer eyeballs branches, no tool

**Pros:** Zero setup.
**Cons:** Not evidence — fails the PRD's provability goal.

## Decision

**We chose Option B** because it gives durable, re-runnable proof on every stack that has a coverage tool, degrades explicitly (not silently) where none exists, and enforces the gate mechanically. Uncovered branches are allowed only with a visible ruling, matching the user's choice of "block merge, allow ruling".

## Consequences

- New steering fields; `sdd-init` and its doctor check learn them.
- New hook `pre-bash-merge-evidence-gate.sh` with its own test suite including a negative path, per `hook-scripts.md` and `test-scripts.md`.
- `evidence.md` becomes a required artifact for every architectural and bounded feature numbered ≥030; spikes and unprefixed chore/release branches are exempt.
- Remote merges (`gh pr merge`, web UI) are guarded only by the skill layer.
