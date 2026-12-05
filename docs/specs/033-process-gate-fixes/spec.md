# Feature 033: Process Gate Fixes

**Type:** bounded
**Status:** Approved
**Version:** 1.0.0
**Created:** 2026-12-05
**Branch:** `033-process-gate-fixes`

## Problem

The end-of-session reminder never reaches the agent, because the `Stop` hook sends it as a display-only `systemMessage` (reported in PR 60). Several gates, CLI rules and skill steps also let the pipeline skip or stall a step.

## Acceptance Criteria

Story 1: the reminder reaches the agent

- [ ] **AC-1.1** Given a session that wrote files in an SDD project When `Stop` fires Then the output carries the reminder in `hookSpecificOutput.additionalContext` with `hookEventName` `Stop`, and has no `systemMessage`
- [ ] **AC-1.2** Given a session already reminded When it writes again and `Stop` fires Then the hook prints nothing
- [ ] **AC-1.3** Given `stop_hook_active` is true When `Stop` fires Then the hook prints nothing and the session still counts as not reminded
- [ ] **AC-1.4** Given the reminder When it is read Then it asks for `session-wrap` only if the work is finished, and does not claim the session has ended

Story 2: gates and numbering

- [ ] **AC-2.1** Given a `spec.md` that is not Approved When `Edit` targets the sibling `plan.md` Then the edit is denied
- [ ] **AC-2.2** Given an Approved `spec.md` When `Edit` targets the sibling `plan.md` Then the edit is allowed
- [ ] **AC-2.3** Given specs up to `032` and branches `fix/65-quote-hook-paths` and `2026-hotfix` When `sdd new` runs Then it assigns `033`
- [ ] **AC-2.4** Given a branch `040-other` with no spec directory When `sdd new` runs Then it assigns `041`

Story 3: no skill step is left open

- [ ] **AC-3.1** Given an approved spec with uncommitted documents When `sdd-execute` starts Then its steps commit the spec directory by name before the first task
- [ ] **AC-3.2** Given a change with no spec When `sdd review-package - <base> <head>` runs Then it writes a package with the diff, marks spec and plan as not provided, and exits 0
- [ ] **AC-3.3** Given a review with no spec When `sdd-review` is followed Then it passes `-` as the spec directory and writes no `evidence.md`
- [ ] **AC-3.4** Given an unclear task When `implementer` reads its instructions Then they say to report `NEEDS_CONTEXT`, not to ask
- [ ] **AC-3.5** Given a failing evidence check When `finishing-a-development-branch` handles it Then it invokes `sdd-review` itself

## Contracts

- Stop reminder state is per session id, kept in `TMPDIR`. Nothing under the project is written.
- Branch numbers count toward the next spec number only when they are exactly three digits. Spec directory numbers always count.
- `sdd review-package` accepts `-` as the spec directory. A missing real directory behaves as it does today.
- Credit the author of PR 60 (`qoole`) with a `Co-Authored-By` line.

## Out of Scope

- Gating `plan.md` writes made through Bash.
- Model pinning, cost measurement, skill evals and `sdd-retro`.
- Commenting on or closing PR 60 without separate approval.
