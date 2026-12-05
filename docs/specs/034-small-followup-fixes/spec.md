# Feature 034: Small Follow-up Fixes

**Type:** bounded
**Status:** Approved
**Version:** 1.0.0
**Created:** 2026-12-05
**Branch:** `034-small-followup-fixes`

## Problem

Docs and usage text left over from feature 033 no longer match the behaviour. The `Stop` reminder also asks for `session-wrap` after it has already run, and shares one marker between sessions that have no id.

## Acceptance Criteria

Story 1: docs match the behaviour

- [ ] **AC-1.1** Given the root `CLAUDE.md` When the hook lifecycle is read Then it says the plan gate covers `Write` and `Edit`, and that the `Stop` reminder reaches the agent once per session
- [ ] **AC-1.2** Given `sdd review-package` called with too few arguments When it prints usage Then the first argument reads `<spec-dir|->`
- [ ] **AC-1.3** Given the release process memory When its version step is read Then it names `scripts/bump-version.sh X.Y.Z` and its `--check` mode
- [ ] **AC-1.4** Given the hook and CLI tests When they are read Then no comment names `systemMessage` as the Stop output, and the branch-number case has no branch that cannot change its result

Story 2: the reminder is not sent when it should not be

- [ ] **AC-2.1** Given a Stop payload with no `session_id` When `Stop` fires after writes Then the hook prints nothing and creates no reminder marker
- [ ] **AC-2.2** Given a session where the `Skill` tool ran `session-wrap` or `sdd-superpowers:session-wrap` When `Stop` fires after writes Then the hook prints nothing
- [ ] **AC-2.3** Given a session where the `Skill` tool ran any other skill When `Stop` fires after writes Then the reminder is sent
- [ ] **AC-2.4** Given a project without `docs/specs/` When the `Skill` tool runs `session-wrap` Then no marker is created

## Contracts

- The reminder marker stays per session id in `TMPDIR`; its path is defined once, in a library under `scripts/lib/`.
- The `Skill` hook that marks the session keeps its integration offer behaviour, including without `.claude/integrations.md`.
- Nothing under the project is written by either hook.

## Out of Scope

- A `session-wrap` the user types that does not pass through the `Skill` tool.
- The `sdd-execute` spec commit (review finding M8): its step appends a progress line first, so there is always something to commit.
- Model pinning, cost measurement, skill evals and `sdd-retro`.
