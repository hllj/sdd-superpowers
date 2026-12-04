# Feature 031: Per-Spec Progress Log and Session Handoff

**Status:** Approved
**Created:** 2026-12-04
**Branch:** `031-per-spec-progress-handoff`
**Input:** [prd.md](prd.md), [ADR 031-per-spec-progress-log](../../adr/031-per-spec-progress-log.md)

---

## Problem Statement

Long-running SDD features span many sessions and context compactions. A fresh session cannot tell which phase a spec is in or what to do next. The only durable record, the feature-030 `ledger.md`, covers execute and review only. No hook loads it, and `session-wrap` never records where work stopped. The rulings, blockers, fix rounds, and findings that pile up per spec have no stable grammar, so a later self-improvement feature (032) cannot mine them.

## Goals

- Every spec has one committed, append-only progress log covering every phase from brainstorm to finish.
- A new or compacted session receives the current phase and the next action without the user restating them.
- Dispatched subagents receive the current phase and the last handoff.
- `session-wrap` proposes a handoff line, approval-gated, and mines this session's progress lines for memory and lesson candidates.
- The log's line grammar (prefixes and bodies) is a stable, versioned contract that feature 032 can parse.

## Non-Goals

- Cross-spec analysis or automatic proposal of memory, rules, or skills (feature 032).
- A mutable status snapshot. Status is always derived from the log.
- Hooks writing to the log. Hooks only read and remind.
- Rewriting legacy lines in spec 030's log, including its identity line.
- Backfilling progress logs for specs 001–029.
- A read fallback for `ledger.md`.
- Correct phase detection inside implementer worktrees whose branch name lacks the `NNN` prefix. Implementers receive their task through the dispatch.

## Users and Context

**Primary users:** Claude:

- the main (controller) session, which resumes after a new session or compaction;
- dispatched subagents, which start cold.

**Secondary users:** SDD practitioners. They read the log to see where a feature stands, and approve handoff lines.

**Usage context:**

- at session start;
- at every phase transition;
- whenever a ruling, blocker, fix, or finding occurs;
- at session end.

**User mental model:** "The progress file is the feature's logbook. The last phase line says where we are; the last handoff says what is next."

## User Stories

### Story 1: Progress log exists for every spec

**As a** controller session
**I want** one progress log per spec directory, with a fixed identity line and typed lines
**So that** every phase leaves a parseable trace in one place

**Acceptance criteria:**

- [ ] **AC-1.1** Given a new feature directory with no progress log When `sdd-brainstorm` or `sdd-specify` begins its first write for that feature Then its instructions direct Claude to create `docs/specs/NNN-slug/progress.md` whose first line is exactly `# SDD progress — spec: docs/specs/NNN-slug/`
- [ ] **AC-1.2** Given a spec directory with a plan or an approved mini-spec but no progress log When `sdd-execute` starts Then its instructions direct Claude to create `progress.md` with the same directory identity line, on both the plan path and the bounded path
- [ ] **AC-1.3** Given every writer skill's `reference.md` When the test extracts each backticked line template from its `### Progress lines` subsection Then every template matches the body grammar of its prefix in Design and Contracts, and the test fails on a template that does not
- [ ] **AC-1.4** Given `docs/specs/031-per-spec-progress-handoff/progress.md` When the grammar check test runs Then line 1 is the identity line and every later line is blank or matches the grammar of one of the eight prefixes, and the test fails on a fixture line that does not

### Story 2: Rename ledger to progress

**As a** maintainer
**I want** the 030 artifact renamed everywhere in one release
**So that** one artifact has one name

**Acceptance criteria:**

- [ ] **AC-2.1** Given the feature branch When a case-insensitive whole-word search for `ledger` runs over `skills/`, `agents/`, `scripts/`, `hooks/`, `tests/` (excluding the test file that performs this search), `README.md`, and `docs/contributing.md` Then it returns no matches
- [ ] **AC-2.2** Given the feature branch When the 030 spec directory is listed Then `progress.md` exists, `ledger.md` does not, and `git log --follow` on `progress.md` shows the ledger's history
- [ ] **AC-2.3** Given 030's `progress.md` When it is compared with the former `ledger.md` Then every former line, including line 1 (`# SDD ledger — plan: …`), is unchanged and in order, and exactly one line, `Phase: finish — complete — 2026-12-04`, has been appended
- [ ] **AC-2.4** Given a spec directory with `progress.md` containing `Ruling:` lines When `scripts/review-package.sh` runs Then the package's Rulings section lists those lines, and the package diff excludes `progress.md`
- [ ] **AC-2.5** Given the plugin manifests When they are read Then `plugin.json` and `marketplace.json` both declare version `5.0.0`, and `CHANGELOG.md` has a 5.0.0 entry naming the rename as breaking

### Story 3: Phase skills record phase transitions

**As a** controller session
**I want** each phase skill to append its own phase lines
**So that** the last `Phase:` line always reflects where the feature is

**Acceptance criteria:**

- [ ] **AC-3.1** Given each of `sdd-brainstorm`, `sdd-specify`, `sdd-plan`, `sdd-execute`, `sdd-review` When its instructions are read Then they direct Claude to append `Phase: <phase> — started — <date>` on entry and `Phase: <phase> — complete — <date>` on completion. Completion means user approval for brainstorm, specify, and plan; the final verification for execute; and the evidence result for review.
- [ ] **AC-3.2** Given a phase skill is entered When the last `Phase:` line in `progress.md` is already `Phase: <same phase> — started — …` Then its instructions direct Claude to append no new `Phase:` line
- [ ] **AC-3.3** Given a phase skill is re-entered after a later phase (for example execute after `review — complete — … — evidence FAIL`, or specify or plan after a MAJOR spec update) When it starts Then its instructions direct Claude to append `Phase: <phase> — started — <date>` as usual
- [ ] **AC-3.4** Given `sdd-review` instructions When the review completes Then they direct Claude to append `Phase: review — complete — <date> — evidence <PASS|FAIL>`
- [ ] **AC-3.5** Given `finishing-a-development-branch` instructions When the user chooses a local merge or PR creation Then they direct Claude to append `Phase: finish — complete — <date>` and commit it on the feature branch before the merge or push. When the user chooses keep or discard, they direct Claude to append nothing.
- [ ] **AC-3.6** Given `sdd-spec-update` instructions When a spec version changes Then they direct Claude to append `Ruling: spec <PATCH|MINOR|MAJOR> v<X.Y.Z>: <change> — <why> — <cost if wrong>` and no `Phase:` line
- [ ] **AC-3.7** Given `sdd-review` and `receiving-code-review` instructions When a review fix lands or a minor finding is deferred Then they direct Claude to append `Fix: <finding-id> — <what> — <test result>` or `Finding: <summary> — deferred` respectively, replacing today's `Final: fixed …` and `Final: minor (deferred): …` lines
- [ ] **AC-3.8** Given `sdd-execute` instructions When an implementer reports BLOCKED or NEEDS_CONTEXT Then they direct Claude to append `BLOCKED: <task-id> — <cause> — <action taken>`
- [ ] **AC-3.9** Given `sdd-execute`, `subagent-driven-development`, and `agents/implementer.md` When they are read Then only the controller is directed to write `progress.md`, and the implementer is told never to write it

### Story 4: New session resumes from the log

**As a** controller session starting fresh or after compaction
**I want** the active spec's phase, handoff, and recent lines injected into my context
**So that** I can resume without the user restating state

**Acceptance criteria:**

- [ ] **AC-4.1** Given an SDD project whose active spec has `progress.md` When the `SessionStart` hook runs Then its context contains a section `=== Active spec progress: <dir>/progress.md ===` holding three things: the last `Phase:` line (or `Phase: none`), the last `Handoff:` line (or `Handoff: none`), and the last 15 lines of the file
- [ ] **AC-4.2** Given a `progress.md` whose last 15 lines exceed the section budget When the progress section is built Then the section is at most 2000 characters, the phase and handoff lines are kept whole, and the tail is truncated from its oldest lines
- [ ] **AC-4.3** Given the same project When the `SessionStart` hook runs Then the sections appear in the order foundation, progress, MEMORY, spec head
- [ ] **AC-4.4** Given an active spec with no `progress.md` When the `SessionStart` hook runs Then no progress section is emitted and the other sections are unchanged
- [ ] **AC-4.5** Given a `progress.md` whose last `Handoff:` line comes before its last `Phase:` line When the progress section is built Then the handoff entry reads `Handoff: stale — <original line>`
- [ ] **AC-4.6** Given the active spec's `progress.md` has at least one `Phase:` line and its last `Phase:` line is not `finish — complete` When `sdd-workflow` starts Then its instructions direct Claude to:
  - read `progress.md` directly;
  - announce `Resuming spec NNN at phase <X>; next: <Y>`;
  - propose the skill given by the Resume Table, without invoking it and without re-running classification.

  `<Y>` is the handoff's `next:` field, or `unknown` when there is no handoff or it is stale.
- [ ] **AC-4.7** Given the active spec's last `Phase:` line is `finish — complete`, or `progress.md` has no `Phase:` line When `sdd-workflow` starts Then no resume announcement is made

### Story 5: Subagents start with the phase

**As a** dispatched subagent
**I want** the current phase and last handoff injected
**So that** I don't act against a stale picture of the feature

**Acceptance criteria:**

- [ ] **AC-5.1** Given an active spec with `progress.md` and `spec.md` When the `SubagentStart` hook runs Then its context contains the existing title and objective, followed by the last `Phase:` and `Handoff:` lines (rendered `none` when absent)
- [ ] **AC-5.2** Given an active spec with `progress.md` containing at least one `Phase:` or `Handoff:` line but no `spec.md` When the `SubagentStart` hook runs Then it emits those two lines
- [ ] **AC-5.3** Given an active spec with no `spec.md`, and either no `progress.md` or one with no `Phase:`/`Handoff:` line When the `SubagentStart` hook runs Then it emits nothing

### Story 6: Session-wrap writes the handoff

**As a** practitioner ending a session
**I want** session-wrap to draft a handoff line for my approval
**So that** the next session knows exactly where to continue

**Acceptance criteria:**

- [ ] **AC-6.1** Given an active spec with `progress.md` whose last `Phase:` line is not `finish — complete` When session-wrap's Quick or Deep Mode presents its digest Then it includes a `**Handoff:**` group with one drafted line `Handoff: <phase> — done: <…> — next: <…> — open: <…|none>`. `<phase>` is the phase of the last `Phase:` line, or `none` if there is none.
- [ ] **AC-6.2** Given an active spec whose last `Phase:` line is `finish — complete` When session-wrap runs Then no handoff is drafted
- [ ] **AC-6.3** Given the drafted handoff When the user chooses Skip, or Select without naming it Then `progress.md` is unchanged
- [ ] **AC-6.4** Given the drafted handoff When the user chooses Save all, or Select naming it Then exactly that line is appended to `progress.md`
- [ ] **AC-6.5** Given `Ruling:`, `BLOCKED:`, `Fix:`, or `Finding:` lines added this session When session-wrap scans for candidates Then its instructions direct it to treat those lines as sources for memory and lesson candidates. "Added this session" means lines in `git diff HEAD -- <progress.md>` plus lines added by commits made during this session.
- [ ] **AC-6.6** Given session-wrap finishes When it reports its closing summary Then the summary includes `handoff written` or `handoff skipped` whenever a handoff was drafted
- [ ] **AC-6.7** Given `skills/session-wrap/SKILL.md` When its words are counted Then it has at most 500 words, with moved detail in `skills/session-wrap/reference.md`

### Story 7: Stop hook reminds about the handoff

**As a** practitioner
**I want** the end-of-session reminder to mention the handoff when relevant
**So that** I don't close a session without one

**Acceptance criteria:**

- [ ] **AC-7.1** Given files were written this session, the active spec has `progress.md`, and its last `Phase:` line is not `finish — complete` When the `Stop` hook runs Then its message contains `append a Handoff via session-wrap`
- [ ] **AC-7.2** Given files were written this session and the active spec has no `progress.md`, or its last `Phase:` line is `finish — complete` When the `Stop` hook runs Then its message is unchanged from today
- [ ] **AC-7.3** Given any `Stop` hook run When it completes Then no file under `docs/specs/` was created or modified by it

## Functional Requirements

### FR-1: Progress log format

**Must:**

- Live at `docs/specs/NNN-slug/progress.md` and be committed.
- Have the first line `# SDD progress — spec: docs/specs/NNN-slug/`. Spec 030's file is the one legacy exception: it keeps its original first line.
- Be append-only. Writers add lines at the end and never edit or delete existing lines.
- Use only the eight prefixes for new lines, each matching its body grammar (Design and Contracts).

**Must not:**

- Store a mutable status field.
- Be written by hooks, implementer agents, or any other subagent.

### FR-2: Derived status

**Must:**

- Define the current phase as the last `Phase:` line.
- Define the current handoff as the last `Handoff:` line, and treat it as stale when it comes before the last `Phase:` line.
- Treat a spec as finished exactly when its last `Phase:` line has phase `finish` and state `complete`.
- Ignore lines with unknown prefixes when deriving status.

### FR-3: Hook library

**Must:**

- Provide `progress_file`, `progress_last_phase`, `progress_last_handoff`, `progress_is_finished`, and `progress_tail` in `scripts/hooks/lib/progress.sh`, with the contracts in Design and Contracts.
- Print empty output and exit 0 when the file is missing.

**Must not:**

- Evaluate file content as code.
- Duplicate the detection logic in `detect-active-spec.sh`.

### FR-4: Rename

**Must:**

- Rename every reference to the ledger artifact, including identity-line formats, prose, and test assertions, to `progress.md`, "progress log", and the directory identity.
- Move 030's file with `git mv` and append its finish line.

**Must not:**

- Keep any `ledger.md` read path.

### FR-5: Writer placement

**Must:**

- Put each writer skill's line templates in a `### Progress lines` subsection of its `reference.md`. Its `SKILL.md` gains at most a one-line pointer.
- Create `skills/session-wrap/reference.md` and bring `session-wrap/SKILL.md` to ≤500 words.

### FR-6: Commit timing

**Must:**

- Commit appended lines together with the work they describe: the same commit, or the next commit made by that phase.
- Leave brainstorm and specify lines written on master uncommitted until the doc-first commit at the start of `sdd-execute`, as spec documents are today.

### FR-7: Bootstrap

**Must:**

- Treat 031's own `progress.md`, created by hand at the start of `sdd-specify`, as the first instance. Every later phase of 031 appends to it under these rules.

## Design and Contracts

### Data Model

- **Progress log:** an ordered list of lines.
  - Line 1 is the identity line.
  - Each later line is blank or `<prefix> <body>`.
  - Body fields are separated by ` — ` (space, em dash, space).
  - Free-text field values must not contain ` — `. Writers use `;` or `-` instead.
- **Tokens:**
  - `<date>` is `YYYY-MM-DD`.
  - `<task-id>` and `<finding-id>` are `[A-Za-z0-9.-]+` (for example `T3`, `T9b`, `I4`, `AC-1.7`).
  - `<n>` is a non-negative integer.

| Prefix | Body grammar |
|--------|--------------|
| `Phase:` | `<brainstorm\|specify\|plan\|execute\|review\|finish> — <started\|complete> — <date>[ — evidence <PASS\|FAIL>]` |
| `Task <task-id>:` | `complete — commits <sha>..<sha> — tests: <result>` |
| `Wave <n>:` | `<check\|complete> — <detail>` |
| `Ruling:` | `<decision> — <why> — <cost if wrong>`. A spec-update decision is `spec <PATCH\|MINOR\|MAJOR> v<X.Y.Z>: <change>` |
| `BLOCKED:` | `<task-id> — <cause> — <action taken>` |
| `Fix:` | `<finding-id> — <what> — <test result>` |
| `Finding:` | `<summary> — <deferred\|noted>` |
| `Handoff:` | `<phase\|none> — done: <text> — next: <text> — open: <text\|none>` |

### Resume Table

| Last `Phase:` line | Proposed skill |
|--------------------|----------------|
| `<X> — started` | the skill for phase X |
| `brainstorm — complete` | `sdd-specify` |
| `specify — complete` | `sdd-plan`, or `sdd-execute` (Native) for a bounded mini-spec |
| `plan — complete` | `sdd-execute` |
| `execute — complete` | `sdd-review` |
| `review — complete — evidence FAIL` | `sdd-execute` |
| `review — complete — evidence PASS` | `finishing-a-development-branch` |
| `finish — complete` | none (no announcement) |

### Interface Contracts

- **`progress_file <spec_dir>`:** prints `<spec_dir>/progress.md` if it exists, otherwise nothing.
- **`progress_last_phase <file>`:** prints the last line starting with `Phase:`, or nothing.
- **`progress_last_handoff <file>`:** prints the last `Handoff:` line, prefixed `Handoff: stale — ` when it comes before the last `Phase:` line, or nothing.
- **`progress_is_finished <file>`:** exit 0 if the last `Phase:` line is `Phase: finish — complete…`, otherwise exit 1.
- **`progress_tail <file> <n>`:** prints the last `n` lines.
- All functions except `progress_is_finished` exit 0. The callers (hooks) render `Phase: none` and `Handoff: none` for empty output.
- **`SessionStart` output:** existing JSON shape, `additionalContext`, 8000-character total cap. Section order: foundation, progress (≤2000 characters), MEMORY, spec head.
- **`SubagentStart` output:** existing JSON shape. Progress lines come after the title and objective, or alone per AC-5.2.
- **`Stop` output:** existing `systemMessage`, plus one sentence under the AC-7.1 condition.
- **Versioning:** the prefixes and body grammars are a contract. Adding a prefix or an optional trailing field is MINOR. Renaming or removing a prefix, or changing a required field, is MAJOR.

## Non-Functional Requirements

### Performance

- Each hook completes in under 5 seconds with a 2,000-line `progress.md`.

### Security

- Log content is treated as data: never evaluated or executed, and passed to `jq` via `--arg`.

### Reliability

- A missing, empty, or malformed `progress.md` never makes a hook exit non-zero or emit invalid JSON.
- Hooks stay no-ops outside SDD projects.

## Error Scenarios

| Scenario | Expected Behavior |
|----------|-------------------|
| `progress.md` missing | Hooks omit progress. `sdd-execute` creates the file. No resume announcement |
| `progress.md` has only the identity line | SessionStart shows `Phase: none` / `Handoff: none`. SubagentStart emits nothing extra. No resume announcement |
| No `Handoff:` line | SessionStart shows `Handoff: none`. `sdd-workflow` reports next as `unknown` |
| Handoff older than last phase | Shown as `Handoff: stale — …`. Next is `unknown` |
| Line with an unknown prefix (legacy 030 lines) | Ignored by status derivation. Shown verbatim in the tail |
| Tail longer than 2000 characters | Oldest tail lines dropped. Phase and handoff kept |
| On master, detection falls back to the newest spec directory, which is finished | No resume, no handoff draft, no Stop handoff reminder |
| Subagent runs in a worktree whose branch lacks the `NNN` prefix | Detection falls back as today. Accepted limitation (Non-Goals) |
| User skips the handoff in session-wrap | No write. Summary says `handoff skipped` |
| Finishing: user keeps or discards the branch | No finish line. The spec stays resumable |

## Open Questions

None. Brainstorm decisions are in prd.md and ADR 031. The spec-challenger questions were answered on 2026-12-04, and all 8 recommended defaults were accepted.

## Out of Scope (Future Considerations)

- Feature 032 `sdd-retro`, which will:
  - mine every spec's `progress.md`;
  - cluster recurring rulings, blockers, fix rounds, and findings;
  - propose memory entries, `.claude/rules/*`, steering edits, or draft skills, each approval-gated.
- Backfilling progress logs for specs 001–029.
- Phase detection inside non-`NNN` worktrees.
