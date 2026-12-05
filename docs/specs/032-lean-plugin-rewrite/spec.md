# Feature 032: Lean Plugin Rewrite (v6.0.0)

**Status:** Approved
**Created:** 2026-12-04
**Version:** 1.1.0
**Last Updated:** 2026-12-05
**Branch:** `032-lean-plugin-rewrite`
**Type:** architectural
**PRD:** [prd.md](prd.md)

---

## Problem Statement

sdd-superpowers v5.0.0 loads too much text on every invocation and states the same rules in several places, so the copies drift apart.

- **Text volume.** There are about 16,000 SKILL.md words across 18 skills. Most skills also have a "REQUIRED READING" reference that is always loaded with them.
- **Hand procedures.** Agents carry out multi-step procedures by hand from prose, and they break. The progress grammar broke twice in 031.
- **Loose agent contracts.** The read-only challenger can write files, the reviewer prompt is generic, and replies are unbounded.
- **Wording-locked tests.** About 150 test assertions check exact wording, so any rewrite turns them red without proving behaviour.

This feature rebuilds the plugin as 13 lean skills over a small tested CLI. It keeps every phase, gate and artifact of the SDD pipeline.

## Goals

- Ship exactly 13 skills.
  - Every SKILL.md is ≤250 words, or ≤300 for the three discipline skills. The total is ≤4,000 words.
  - Every shipped reference file is ≤800 words.
- Every load-bearing rule in the Load-Bearing Rules table is stated in exactly one shipped file.
- Hand procedures become 8 tested `sdd` subcommands. Progress lines are validated when they are written.
- The 3 agents get pinned tools and a bounded reply contract. SubagentStart fires only for them.
- All 8 hooks keep their current behaviour.
- Wording-locked tests are replaced by structural lint and behaviour tests.
- The user works only in chat: describe, answer, approve the spec, then sign off at the end. The agent runs every `sdd` command itself.
- Release 6.0.0, with every breaking change listed.

## Non-Goals

- **Pipeline:** no change to the phases, the four hard gates, the classification paths, or the 031 progress grammar and Resume Table. The only workflow change is Story 11: plan approval and the execution-mode question are removed as user stops.
- **Hooks:** no hook is added or removed.
- **CLI:** no subcommands beyond the 8 in Design and Contracts. Specifically there is no `integrate`, `wave-check`, `check-branch` or `check-commit`.
- **Evals:** no `sdd-retro`, and no behaviour eval suite.
- **History:** no rewrite of historical specs, ADRs, lessons or legacy `progress.md` lines.

## Users and Context

**Primary users:** Claude, in three roles:

- the main session, called the controller, following SDD;
- the dispatched agents `implementer`, `spec-challenger` and `code-reviewer`;
- hooks that inject context or gate actions.

**Secondary users:** practitioners who install the plugin and approve gates, and plugin contributors.

**Usage context:** every SDD session loads `sdd-workflow` and then one phase skill at a time. Hooks run on session start, writes, Bash commands, subagent start and stop.

**User mental model:** "one skill per lifecycle step, each short; the `sdd` command does the fiddly parts; gates still stop me."

## User Stories

### Story 1: A lean, linted skill set

**As a** controller session
**I want** each skill to be a short list of steps and gates with on-demand references
**So that** invoking a skill costs little context and every rule has one home

**Acceptance criteria:**

- [ ] **AC-1.1** Given the shipped plugin When `skills/` is listed Then it contains exactly these 13 skill directories, each holding a `SKILL.md`, and no others: `sdd-workflow`, `sdd-init`, `sdd-integrations`, `sdd-brainstorm`, `sdd-specify`, `sdd-plan`, `sdd-execute`, `sdd-review`, `finishing-a-development-branch`, `session-wrap`, `test-driven-development`, `systematic-debugging`, `verification-before-completion`.
- [ ] **AC-1.2** Given the shipped skills When `sdd lint skills` runs Then it exits 0.
- [ ] **AC-1.3** Given the shipped skills When body words are counted Then:
  - every SKILL.md is ≤250 words;
  - `test-driven-development`, `systematic-debugging` and `verification-before-completion` are ≤300 each;
  - the 13 together total ≤4,000;
  - every `.md` file under `skills/*/references/` is ≤800 words.
- [ ] **AC-1.4** Given a fixture skill directory with any one of the following defects When `sdd lint skills <dir>` runs Then it exits 1 and prints one line naming the file and the violated rule:
  - a SKILL.md over its word limit;
  - a missing `## Gates` section;
  - a description not starting with "Use when";
  - a relative link to a missing file;
  - a `sdd-superpowers:<name>` reference to a non-existent skill.
- [ ] **AC-1.5** Given the repository When `skills/`, `agents/`, `scripts/`, `hooks/`, `bin/`, `README.md` and `docs/contributing.md` are searched for the removed names Then there are no matches. The removed names are `subagent-driven-development`, `receiving-code-review`, `sdd-spec-update`, `using-git` and `writing-skills`. `CHANGELOG.md` is exempt.
- [ ] **AC-1.6** Given the repository When `.claude/skills/writing-skills/SKILL.md` is read Then it exists, and `skills/writing-skills/` does not.
- [ ] **AC-1.7** Given the rewritten skills When the reviewer checks the Load-Bearing Rules table Then each rule is stated in its owning file and is not restated in any other shipped file. Other files may refer to the owning skill by name.

### Story 2: Discipline, brainstorm and init content

**As a** practitioner
**I want** the discipline skills, brainstorm and init to keep their ideas without the bulk
**So that** they still guide behaviour but load quickly and scaffold valid files

**Acceptance criteria:**

- [ ] **AC-2.1** Given `test-driven-development`, `systematic-debugging` and `verification-before-completion` When their SKILL.md is read Then each contains an Iron Law, numbered core steps and a Red flags list.
- [ ] **AC-2.2** Given the shipped plugin When files are listed Then:
  - none of `test-pressure-1.md`, `test-pressure-2.md`, `test-pressure-3.md` or `test-academic.md` exists;
  - `skills/systematic-debugging/find-polluter.sh` and `condition-based-waiting-example.ts` still exist, under the skill's directory or its `references/`, and stay linked from a reference.
- [ ] **AC-2.3** Given `sdd-brainstorm` When its files are listed Then:
  - no `scripts/` directory, `visual-companion.md`, `server.cjs`, `helper.js` or `frame-template.html` exists;
  - `references/visual-mockups.md` exists and describes presenting UI or layout options as mockups rendered inline in Claude Code and iterating on them during the dialogue.
- [ ] **AC-2.4** Given `sdd-init` When its files are listed Then `templates/` contains one file per scaffolded artifact: `foundation.md`, the 4 steering files, `integrations.md`, `MEMORY.md`, `claude-md.md` and `git-convention.md`. No template or step writes `.claude/settings.json`.
- [ ] **AC-2.5** Given a fresh project with no `CLAUDE.md` and no `docs/specs/` When `sdd-init` completes Then:
  - `.claude/memory/MEMORY.md` exists;
  - `.gitignore` contains a `.sdd/` line;
  - every file it wrote matches one of the templates.

### Story 3: Know where a feature stands

**As a** controller session
**I want** one command that reports the active spec's phase, handoff and next skill
**So that** routing and resume don't depend on reading the log by hand

**Acceptance criteria:**

- [ ] **AC-3.1** Given an active spec whose `progress.md` has Phase and Handoff lines When `sdd status` runs Then it prints the four-line Status Format, with `Next:` taken from the Resume Table, and exits 0.
- [ ] **AC-3.2** Given each row of the Resume Table, set up as a fixture When `sdd status` runs Then `Next:` shows that row's skill. At `specify — complete` it shows `sdd-execute (Native)` when `spec.md` has `**Type:** bounded`, and `sdd-plan` otherwise, including when the Type line is missing.
- [ ] **AC-3.3** Given a Handoff line that comes before the last Phase line When `sdd status` runs Then the `Handoff:` line is printed with the `stale — ` marker defined in 031.
- [ ] **AC-3.4** Given any of the following When `sdd status` runs Then it prints `Spec: none` with `Next: none` and exits 0:
  - a directory with no `docs/specs/`;
  - an SDD project with no spec directories;
  - a branch with no leading number, such as `master`, even when spec directories exist;
  - a numbered branch with no matching spec directory.
- [ ] **AC-3.7** Given an active spec with no `progress.md`, a `progress.md` holding only the identity line, or a last `Phase:` line whose phase is not in the grammar When `sdd status` runs Then `Next:` is `unknown`. Given the last Phase line is `finish — complete`, `Next:` is `none`.
- [ ] **AC-3.5** Given `sdd-workflow` When its SKILL.md is read Then it injects `sdd status` output with the `` !`sdd status` `` syntax, its frontmatter declares `allowed-tools: Bash(sdd status)`, and it routes to resume only when `Next:` names a skill (not `none` or `unknown`).
- [ ] **AC-3.6** Given the same fixtures as the existing SessionStart tests When `session-start.sh` runs Then its output is unchanged. Both it and `sdd status` read the log through the same library functions: `progress_last_phase`, `progress_last_handoff` and `progress_is_finished`.

### Story 4: Start a feature in one step

**As a** controller session
**I want** `sdd new <slug>` to create the spec directory, progress log and branch
**So that** numbering and branch creation have one owner

**Acceptance criteria:**

- [ ] **AC-4.1** Given spec directories numbered up to `031` and no branch with a higher number When `sdd new my-feature` runs on `master` Then:
  - it creates `docs/specs/032-my-feature/progress.md` whose only line is the 031 identity line;
  - it creates and switches to branch `032-my-feature`;
  - it prints `docs/specs/032-my-feature`;
  - it exits 0.
- [ ] **AC-4.2** Given the current branch is not `main` or `master` When `sdd new my-feature` runs Then it creates the directory and log, stays on the current branch, and writes a warning to stderr if the branch is not named `NNN-my-feature`. It exits 0.
- [ ] **AC-4.3** Given an invalid slug (uppercase, spaces, leading or trailing hyphen, or empty) When `sdd new` runs Then it exits 2 and creates nothing.
- [ ] **AC-4.4** Given branch `032-my-feature` already exists, and the current branch is `master` When `sdd new my-feature` runs Then it exits 1, names the existing branch, and creates nothing.
- [ ] **AC-4.6** Given `docs/specs/` tops out at `031` but a local or remote-tracking branch `033-other` exists When `sdd new my-feature` runs Then the new number is `034`.
- [ ] **AC-4.7** Given a spec directory `031-my-feature` exists When `sdd new my-feature` runs Then it exits 1, names the existing directory, and creates nothing.
- [ ] **AC-4.8** Given a detached HEAD, or a directory outside any git repository When `sdd new my-feature` runs Then it exits 1 and creates nothing.
- [ ] **AC-4.9** Given `sdd new` succeeds When `git status` and `git log` are inspected Then no commit was made.
- [ ] **AC-4.5** Given `sdd-brainstorm` and `sdd-specify` When their SKILL.md is read Then their first step that creates a spec calls `sdd new`.

### Story 5: Progress lines that can't break the grammar

**As a** controller session
**I want** `sdd progress add` to validate before appending
**So that** the log stays parseable for resume and for `sdd-retro`

**Acceptance criteria:**

- [ ] **AC-5.1** Given a spec directory and a line that is valid under the 031 grammar When `sdd progress add <dir> "<line>"` runs Then the line is appended as the last line and the command exits 0.
- [ ] **AC-5.2** Given any one of the following When `sdd progress add` runs Then it exits 1, prints the reason, and leaves the file byte-identical:
  - an unknown prefix;
  - a missing required field;
  - a bad enum or date;
  - a free-text field containing ` — `;
  - an embedded newline;
  - the `Final:` line from `progress_bad_line.md`.
- [ ] **AC-5.3** Given the last `Phase:` line is `<p> — started` When `sdd progress add` is given `Phase: <p> — started — <date>` Then nothing is appended, a `skipped: duplicate started` notice goes to stderr, and the exit code is 0.
- [ ] **AC-5.4** Given a spec directory without `progress.md` When `sdd progress add` runs with a valid line Then the file is created with the identity line followed by that line.
- [ ] **AC-5.5** Given the 031 fixtures `progress_normal.md`, `progress_finished.md`, `progress_reopened.md`, `progress_stale_handoff.md`, `progress_crlf.md` and `progress_identity_only.md` When `sdd lint progress` runs on each Then it exits 0. Given `progress_bad_line.md`, it exits 1 and names the offending line number.
- [ ] **AC-5.6** Given every `### Progress lines` subsection in the shipped skills When each backticked template is checked with `<…>` placeholders treated as fields Then each one is valid under the grammar.
- [ ] **AC-5.7** Given this feature's own `progress.md` When `sdd lint progress` runs Then it exits 0. Lines written before `sdd progress add` existed were written by hand.

### Story 6: Dispatch with briefs and short replies

**As a** controller session
**I want** each implementer to get a brief file and return a short reply with a report file
**So that** agents get exactly their task and my context doesn't fill with reports

**Acceptance criteria:**

- [ ] **AC-6.1** Given a plan with `## Global Constraints` and `### Task T3: …` When `sdd brief <plan> T3` runs Then:
  - it writes `<main-root>/.sdd/<NNN-slug>/briefs/T3.md` containing the Global Constraints section and the T3 section verbatim, and nothing else, where `<NNN-slug>` is the plan's spec directory name;
  - it creates `<main-root>/.sdd/<NNN-slug>/reports/` and deletes any existing `reports/T3.md`;
  - [REWRITE] it prints the absolute brief path and the report path relative to the implementer's working root (its worktree, or the main checkout for an in-place run), in the Brief Output Format;
  - it exits 0.
- [ ] **AC-6.2** Given the command runs inside a linked worktree of the repository When `sdd brief` runs Then the files are written under the main checkout's `.sdd/`, not the worktree's.
- [ ] **AC-6.3** Given a task id not present in the plan, or a plan path that does not exist When `sdd brief` runs Then it exits 1, names what is missing, and writes nothing.
- [ ] **AC-6.4** Given `sdd-execute` When its files are read Then `references/dispatch.md` defines the dispatch shape from Design and Contracts. No other shipped file restates that shape.
- [ ] **AC-6.5** Given `agents/implementer.md` When read Then:
  - its frontmatter has `model: sonnet` and `disallowedTools: Agent`;
  - [REWRITE] its body says to read the brief first, write the full report to the given report path relative to its working root without committing it, and reply in at most 15 lines with Status, commits, a one-line test result, concerns and the report path.
- [ ] **AC-6.6** Given `.gitignore` in this repository When read Then it contains a `.sdd/` line.

### Story 7: Review, evidence and merge on shared code

**As a** controller session
**I want** packaging, evidence checks and the merge gate to share one implementation
**So that** review and finish can't disagree with the hook

**Acceptance criteria:**

- [ ] **AC-7.1** Given the cases from today's `test_review_package.sh`, moved to `tests/cli/test_sdd_review_package.sh` When run against `sdd review-package` with the same arguments Then every case passes.
- [ ] **AC-7.2** Given the repository When files are listed Then `scripts/review-package.sh` does not exist.
- [ ] **AC-7.3** Given a spec directory When `sdd evidence-check <dir> [--ref <commit>]` runs Then it reads `evidence.md` from the working copy, or from `<commit>`'s tree when `--ref` is given, and:
  - with an `evidence.md` containing the exact line `**Status:** PASS`, it exits 0;
  - when the file is missing, it exits 1 naming `no evidence.md`;
  - when the status is FAIL, it exits 1 naming `Status FAIL`;
  - when there is no status line, it exits 1 naming `no Status line`.
- [ ] **AC-7.7** Given the merge hook and `finishing-a-development-branch` When their files are read Then both call the same library function as `sdd evidence-check`. The hook passes the merge head as the ref and alone applies the existing exemption for features below 030. Finishing commits the finish line first and then checks with `--ref HEAD`.
- [ ] **AC-7.4** Given every case in today's `test_pre_bash_merge_evidence_gate.sh` When run against the rewritten hook Then every case passes. The hook script is ≤60 lines, and its tokenizer lives in `scripts/lib/`.
- [ ] **AC-7.5** Given `sdd-review` When its files are read Then:
  - it owns the fix-pass rules formerly in `receiving-code-review`: verify each finding against the spec and the code before acting; the spec overrides YAGNI; clarify unclear items before implementing any; one fix pass, RED→GREEN;
  - its Ruling template has the 3 grammar fields;
  - deferred minors use `Finding:`.
- [ ] **AC-7.6** Given `agents/code-reviewer.md` When read Then:
  - its frontmatter has `model: opus`, `tools: Read, Grep, Glob, Bash` and a one-line description starting "Use when";
  - its body requires re-running tests and coverage, an AC→test matrix, a verdict per Review Focus entry, Critical/Important/Minor findings, uncovered changed branches, and a "Declined to judge" list.

### Story 8: Steering, plan and memory checks as commands

**As a** controller session
**I want** steering lookup and plan and memory checks as commands
**So that** skills stop copying the same procedure

**Acceptance criteria:**

- [ ] **AC-8.1** Given steering files where only some list `sdd-plan` in `loaded-by` When `sdd steering sdd-plan` runs Then:
  - it prints exactly the matching files, each preceded by `=== <path> ===`;
  - it exits 0;
  - with no matches, or no steering directory, it prints nothing and exits 0.
- [ ] **AC-8.2** Given the shipped skills When searched for the steering lookup procedure (`loaded-by` scanning instructions) Then it appears in no SKILL.md or reference. The skills call `sdd steering <skill>` instead.
- [ ] **AC-8.3** Given `sdd lint plan` When it runs on the following plans Then:
  - on 031's `plan.md`, it exits 0;
  - on `plan_template_fence_outside_wave0.md`, it exits 1;
  - on a plan whose task lacks `**Test cases:**`, it exits 1;
  - on a plan with 6 Review Focus entries, it exits 1.
- [ ] **AC-8.4** Given the existing `test_post_write_memory_validate.sh` cases When run against the rewritten hook Then every case passes. `sdd lint memory <file>` reports the same issues for the same inputs and exits 1 when there are any.

### Story 9: Agents with pinned tools and scoped context

**As a** practitioner
**I want** agents to have only the tools their role needs and SDD context only where it helps
**So that** a "read-only" agent cannot write and unrelated agents aren't fed spec text

**Acceptance criteria:**

- [ ] **AC-9.1** Given `agents/spec-challenger.md` When read Then its frontmatter has `model: opus` and `tools: Read, Grep, Glob`.
- [ ] **AC-9.2** Given `hooks/hooks.json` When read Then the SubagentStart entry has the matcher `^(sdd-superpowers:)?(implementer|spec-challenger|code-reviewer)$`.
- [ ] **AC-9.3** Given a SubagentStart payload When `subagent-start.sh` runs Then:
  - with `agent_type` `Explore` or `my-code-reviewer`, it emits nothing and exits 0;
  - with `agent_type` `implementer` or `sdd-superpowers:implementer`, it emits the same context as today;
  - with no `agent_type` field, it behaves as today;
  - the test fixtures include payloads with and without `agent_type`.
- [ ] **AC-9.4** Given the brainstorm PRD-reviewer dispatch template When read Then it names `model: sonnet` explicitly.

### Story 10: Same hooks, simpler internals, honest tests, clear release

**As a** contributor
**I want** hooks to share libraries, tests to check behaviour, and the release to list what broke
**So that** the plugin stays easy to change and to upgrade

**Acceptance criteria:**

- [ ] **AC-10.1** Given `hooks/hooks.json` When read Then it registers the same 8 scripts for the same events and matchers as v5.0.0, except for the SubagentStart matcher added by AC-9.2.
- [ ] **AC-10.2** Given every hook test file that remains When `bash tests/hooks/run_all.sh` runs Then every pre-existing case passes. Only paths change to the moved library.
- [ ] **AC-10.3** Given the repository When files are listed Then:
  - `tests/hooks/test_pipeline_contracts.sh`, `tests/hooks/test_progress_contracts.sh`, `tests/016-verify-skill-structure.sh` and `tests/hooks/test_skill_structure_016.sh` do not exist;
  - `scripts/hooks/lib/` does not exist;
  - `scripts/lib/` holds the shared libraries.
- [ ] **AC-10.4** Given `bash tests/hooks/run_all.sh` When it runs Then it executes the hook tests, every `tests/cli/test_sdd_*.sh` and `sdd lint skills`, and prints a total with 0 failed files.
- [ ] **AC-10.5** Given the CLI tests When counted Then each of the 8 subcommands has a test file with at least one negative case.
- [ ] **AC-10.6** Given the CLI and structural tests When run Then they assert all of the following:
  - every agent's and pinned skill's `model` frontmatter;
  - `plugin.json` and `marketplace.json` versions are equal;
  - the evidence template has its required sections and starts at `**Status:** FAIL`;
  - the `test-strategy` steering template has the coverage keys.
- [ ] **AC-10.7** Given both manifests When read Then `version` is `6.0.0`, and `jq .` passes on them and on `hooks/hooks.json`.
- [ ] **AC-10.8** Given `CHANGELOG.md` When read Then `## [6.0.0]` has a `### BREAKING` list naming:
  - the five removed or merged skills;
  - `scripts/review-package.sh` → `sdd review-package`;
  - `sdd-init` no longer writing `.claude/settings.json`;
  - the removal of the visual companion server.
- [ ] **AC-10.9** Given `README.md` When read Then a Requirements section states the minimum Claude Code version that puts plugin `bin/` on PATH. The 8 `sdd` subcommands are documented in `docs/contributing.md` as agent-facing tools, not in the README usage section.
- [ ] **AC-10.10** Given `.claude/rules/skill-writing.md`, `CLAUDE.md` and `docs/contributing.md` When read Then they describe:
  - the Steps/Gates/References shape and its word limits;
  - `bin/sdd` and `scripts/lib/`;
  - `tests/cli/`;

  and none of them requires `<examples>` or a "gate bypass" entry.

### Story 11: Conversation-first use

**As a** practitioner using Claude Code or another coding agent
**I want** to describe a feature in chat, answer the agent's questions, approve the spec, and then let the agent work and verify
**So that** I never run SDD commands or read raw tool output myself

**Acceptance criteria:**

- [ ] **AC-11.1** Given every shipped SKILL.md and reference When searched Then none of them tells the user to run an `sdd` command. Every `sdd` call is an agent step ("run `sdd status`"), and the skills say to report the result in plain language.
- [ ] **AC-11.2** Given `sdd-workflow` When the user describes a feature in one message Then the skill's steps lead the agent to do the following without asking the user to name a skill or a phase:
  - classify the work;
  - choose brainstorm or specify;
  - run `sdd new` itself;
  - start asking questions one at a time.
- [ ] **AC-11.3** Given the pipeline After spec approval When the skills are followed Then the agent stops for the user only at these points:
  - the evidence sign-off of Rulings and Deferred Minors in `sdd-review`;
  - the integration choice in `finishing-a-development-branch`;
  - the 4 stop conditions in `sdd-execute`;
  - a MAJOR spec change.

  It does not stop for plan approval or for the execution-mode choice.
- [ ] **AC-11.4** Given `sdd-plan` When the plan is written Then:
  - the agent saves `plan.md` without waiting for approval;
  - it posts a summary of at most 10 lines (waves, task count, chosen mode with a one-sentence reason);
  - it records the mode as a `Ruling:` progress line;
  - it continues to `sdd-execute`, unless the user interrupts.
- [ ] **AC-11.5** Given `sdd-workflow` resumes a feature When it announces the state Then the announcement is one plain sentence naming the feature, its phase and the next step, for example "Feature 032 is planned; next I'll start building Wave 1." It does not paste the raw `sdd status` lines.
- [ ] **AC-11.6** Given each approval point (PRD and ADRs, spec, evidence sign-off, integration choice) When reached Then the agent asks one question with concrete options that the user can answer in chat, and does not require the user to edit a file.
- [ ] **AC-11.7** Given `README.md` When read Then its usage section walks through the chat flow: describe → answer questions → approve the spec → the agent plans, builds and reviews → sign off on evidence → choose merge or PR. It does not ask the user to type `sdd` commands.

## Functional Requirements

### FR-1: Skill set and shape

**Must:**
- Ship exactly the 13 skills in AC-1.1. Each SKILL.md has:
  - frontmatter with `name`, a `description` starting "Use when", `model`/`effort` only where the current skill pins them, and `allowed-tools` only where a skill injects a command;
  - one H1;
  - `## Steps` as a numbered list;
  - `## Gates` with one line per hard rule;
  - `## References` with one line per supporting file, saying when to read it.
- Put detail in `references/*.md` and artifacts in `templates/`. The supporting files must be linked from SKILL.md.
- State each rule in the Load-Bearing Rules table in its owning file only.
- Carry over every rule in that table, merged skills included.
- Keep model and effort pins as in v5.0.0:
  - `sdd-brainstorm`, `sdd-specify` and `sdd-plan`: opus;
  - `systematic-debugging`: sonnet with high effort;
  - every other skill keeps whatever pins it has today.

**Must not:**
- Require `<examples>`, When to Use, Constraints or Error Handling sections.
- Use a blanket "REQUIRED READING" pointer.
- Restate another skill's rules. Refer to the skill by name instead.

### FR-2: Content moves

**Must:**
- Move `writing-skills` to `.claude/skills/writing-skills/` and trim it to the same shape.
- Delete the test-pressure files and the visual companion files.
- Add `sdd-brainstorm/references/visual-mockups.md`.
- Rebuild `sdd-init` on `templates/`.
- Resolve the stale or contradictory statements found in the inventory. The rewrite must contain none of:
  - "Step 5.4";
  - `Final:` lines in templates;
  - "tasks/phases" wording;
  - the foundation-exists STOP/continue contradiction;
  - a 2-field Ruling.

**Must not:**
- Write `.claude/settings.json` from `sdd-init`.
- Delete `find-polluter.sh` or `condition-based-waiting-example.ts`.

### FR-3: `sdd` CLI

**Must:**
- Provide `bin/sdd` with exactly the 8 subcommands in Interface Contracts. The `lint` subcommand has 4 targets.
- Put all logic in `scripts/lib/*.sh`, which the hooks also use.
- Follow the exit-code convention.
- Treat file contents and arguments as data.
- Make `sdd status` and `sdd steering` exit 0 in every non-error situation, because their output is injected into skills and a failing injection aborts the skill.

**Must not:**
- Evaluate file content or arguments as code.
- Make network calls.
- Depend on anything beyond Bash, `git`, `jq` and standard Unix tools.

### FR-4: Agents and dispatch

**Must:**
- Pin agent tools and models as in AC-6.5, AC-7.6 and AC-9.1.
- Define the dispatch shape once, in `sdd-execute/references/dispatch.md`.
- Pass an absolute brief path, and a report path relative to the implementer's working root.
- Escalate to `model: opus` after a task's second failure.

**Must not:**
- Paste earlier tasks' history into a dispatch.
- Leave a dispatch's model to inheritance.

### FR-5: Hooks

**Must:**
- Keep the 8 hook registrations and their behaviour (AC-10.1, AC-10.2).
- Source shared logic from `scripts/lib/`.
- Add the SubagentStart matcher and the in-script `agent_type` filter.

**Must not:**
- Add hooks.
- Remove hooks.
- Write files from a gate hook.

### FR-6: Conversation-first

**Must:**
- Treat every `sdd` subcommand as an agent tool. Skills phrase each call as an agent step and report results in plain language.
- Limit user stops after spec approval to those in AC-11.3.
- Ask each approval as one chat question with concrete options.

**Must not:**
- Tell the user to run an `sdd` command, or paste raw CLI output to the user unless asked.
- Wait for plan approval or for an execution-mode choice.

### FR-7: Tests and release

**Must:**
- Remove the wording-locked tests.
- Add behaviour tests for the CLI and run them together with the lint in `run_all.sh`.
- Bump to 6.0.0.
- Document the breaking changes.

**Must not:**
- Leave any test asserting exact skill prose, except where an AC above names a required phrase.

## Design and Contracts

### Load-Bearing Rules

The rewrite must keep every rule below, stated once, in the owning file. The file is the skill's `SKILL.md`, or one of its references.

| Rule | Owner |
|---|---|
| Subagents skip the workflow skill | `sdd-workflow` |
| New project (no CLAUDE.md, no docs/specs) → `sdd-init` | `sdd-workflow` |
| Resume before classifying | `sdd-workflow` |
| Classification (spike/bounded/architectural); ambiguous → heavier; upgrade, never downgrade | `sdd-workflow` |
| Progress rules: no duplicate `started`, re-entry appends `started`, append-only. `sdd progress add` enforces the duplicate rule | `sdd-workflow` |
| Integration offers are confirmed one at a time | `sdd-workflow` |
| No specify until `prd.md` and every linked ADR are approved | `sdd-brainstorm` |
| ADRs go Proposed→Accepted; a superseded ADR is never deleted | `sdd-brainstorm` |
| PRD review loop runs at most 3 times | `sdd-brainstorm` |
| No code or architecture before the spec is approved | `sdd-specify` |
| AC IDs `AC-N.M` in Given/When/Then; `**Type:** bounded\|architectural` header written on every spec | `sdd-specify` |
| spec-challenger runs only for architectural specs | `sdd-specify` |
| `Status: Approved` is set only after the user approves | `sdd-specify` |
| Spec changes are classified PATCH/MINOR/MAJOR, with version and Changelog; `[NEW]`/`[INVALIDATED]`/`[REWRITE]` markers; a spec Ruling and no Phase line | `sdd-specify` |
| No plan without an approved spec and zero `[NEEDS CLARIFICATION]`; the plan is saved without user approval, with a ≤10-line summary posted and the mode recorded as a Ruling | `sdd-plan` |
| Plan task fields; code only in Wave 0; wave rule; Review Focus ≤5 | `sdd-plan` |
| Not on main/master; Parallel mode never implements in-session | `sdd-execute` |
| Wave check; 2+ tasks dispatched in one message with worktree isolation; base SHA alignment | `sdd-execute` |
| Integration in plan order; green between integrations | `sdd-execute` |
| Status handling (DONE, DONE_WITH_CONCERNS, NEEDS_CONTEXT, BLOCKED); opus after the second failure; 4 stop conditions, a Ruling for anything else | `sdd-execute` |
| Pre-dispatch conflict scan | `sdd-execute` |
| Commit convention; never `git add -A` | `sdd-execute` |
| `execute — complete` only after verification; "Rulings I made" list | `sdd-execute` |
| One review, one fix pass, RED→GREEN; Minors deferred as `Finding:` | `sdd-review` |
| Verify each finding before acting; the spec overrides YAGNI; clarify before implementing | `sdd-review` |
| PASS needs coverage ≥ threshold, every uncovered branch tested or ruled, and user approval; set only after approval | `sdd-review` |
| Tests pass before options; evidence gate for features ≥030 | `finishing-a-development-branch` |
| Exactly 3 options; discard only on explicit request with typed `discard` | `finishing-a-development-branch` |
| Finish line committed before merge or PR; worktree cleanup never forced | `finishing-a-development-branch` |
| No memory or lesson write without approval; quick mode ≤5 candidates; Handoff group rules | `session-wrap` |
| TDD Iron Law (no code without a failing test); 3+ failed fixes → architectural stop | `test-driven-development` / `systematic-debugging` |
| No completion claim without fresh evidence; CI evidence only for the HEAD SHA | `verification-before-completion` |
| Manifest format; append-only; bundled skills excluded by resolved path | `sdd-integrations` |

### Interface Contracts

**Exit codes, for all subcommands:**

| Code | Meaning |
|---|---|
| 0 | Success, or an informational skip |
| 1 | Check failed, or a precondition is unmet |
| 2 | Usage error |

Every failure prints a one-line reason to stderr.

**Active spec:** for `sdd status`, `sdd brief` and the other CLI commands, the active spec is the `docs/specs/` directory whose number matches the current branch's leading number. There is no fallback. Hooks keep today's `detect_active_spec` logic, including its most-recently-modified fallback.

**Main root:** the parent of `git rev-parse --path-format=absolute --git-common-dir`.

| Command | Arguments | Output (stdout) | Notes |
|---|---|---|---|
| `sdd status` | none | Status Format | Always exits 0 |
| `sdd new <slug>` | slug matching `^[a-z0-9]+(-[a-z0-9]+)*$` | spec dir path | `NNN` = the highest numeric prefix across `docs/specs/*` and all local and remote-tracking branch names, + 1, zero-padded to 3 digits. Order: validate the slug; compute NNN; refuse if the slug exists under any number; on main/master, create the branch; create the directory and log. No commit. |
| `sdd progress add <spec-dir> "<line>"` | one line | nothing | Validation per the 031 grammar |
| `sdd brief <plan> <task-id>` | plan path, id such as `T3` | Brief Output Format | Task section: from `### Task <id>:` up to the next `### ` or `## ` heading |
| `sdd review-package <spec-dir> <base> <head> [coverage-file]` | unchanged | unchanged | Exit 2 on bad refs, as today |
| `sdd evidence-check <spec-dir> [--ref <commit>]` | spec dir, optional commit | nothing | Reasons as in AC-7.3 |
| `sdd steering <skill>` | skill name | `=== <path> ===` followed by the content, for each match | Always exits 0 |
| `sdd lint skills [dir]` | default: the plugin `skills/` | violations, one per line: `<file>: <rule>` | — |
| `sdd lint plan <file>` | plan path | violations | — |
| `sdd lint memory <file>` | memory file | violations | Same rules as today's hook |
| `sdd lint progress <file>` | progress path | violations: `<file>:<line>: <reason>` | — |

**Status Format.** Exactly four lines:

```text
Spec: <spec-dir|none>
Phase: <last Phase line body|none>
Handoff: <last Handoff line body, prefixed "stale — " when stale|none>
Next: <skill from Resume Table|none|unknown>
```

When `Spec: none`, the other three lines are `none`. `Next:` is `none` for a finished spec, `unknown` when there is no `progress.md`, only the identity line, or an unrecognised phase, and otherwise the Resume Table skill. At `specify — complete`, the Resume Table branch is chosen from the spec's `**Type:**` line, defaulting to architectural.

**Brief Output Format:**

```text
brief: <main-root>/.sdd/<NNN-slug>/briefs/<task-id>.md
report: .sdd/<NNN-slug>/reports/<task-id>.md   (relative to the implementer's working root)
```

**Dispatch shape.** This is defined in `sdd-execute/references/dispatch.md`:

```text
<one line: where this task fits>
Read first: <brief path>   (your requirements; use its values verbatim)
Prior decisions: <only interfaces/rulings this task consumes, or "none">
Worktree: <path>   Base SHA: <sha>
Write your full report to: <report path>   (relative to your working root; never commit it)
Reply in ≤15 lines: Status, commits, one-line test result, concerns, report path.
```

**Word counting.** Words are counted with `wc -w` over the file with its frontmatter removed.

**Progress grammar and Resume Table:** spec 031, Design and Contracts, unchanged.

## Non-Functional Requirements

### Performance

- Each `sdd` subcommand except `review-package` finishes in under 1 second on this repository, and on a 2,000-line `progress.md`.
- Each hook still finishes in under 5 seconds.

### Security

- Arguments and file contents are never evaluated as code.
- `sdd progress add` and `sdd new` write only inside the given spec directory, or inside `docs/specs/`.
- `sdd brief` writes only under `<main-root>/.sdd/<NNN-slug>/`.

### Reliability

- `sdd status` and `sdd steering` never exit non-zero, because a failing `` !`cmd` `` aborts the skill.
- Hooks still emit valid JSON, or nothing, on every input.

## Error Scenarios

| Scenario | Expected Behavior |
|----------|-------------------|
| `sdd` not on PATH (old Claude Code) | The skill's `` !`sdd status` `` fails visibly. The README Requirements section names the minimum version. The ADR fallback is to switch skills to `${CLAUDE_PLUGIN_ROOT}/bin/sdd`. |
| `sdd new` while the target branch exists, the slug exists, HEAD is detached, or there is no git repo | Exit 1, nothing created (AC-4.4, AC-4.7, AC-4.8) |
| Task retried after a failure | `sdd brief` deletes the old report first, so the controller cannot read a stale result (AC-6.1) |
| `sdd progress add` with an invalid line | Exit 1, file unchanged (AC-5.2) |
| `sdd brief` from a worktree | Writes to the main checkout's `.sdd/` (AC-6.2) |
| `sdd brief` with an unknown task | Exit 1, nothing written (AC-6.3) |
| Legacy 030 `progress.md` checked by `sdd lint progress` | Fails on the legacy lines. Lint is not run on 030 in tests. |
| SubagentStart for an unrelated agent | No output (AC-9.3) |
| A plugin agent reported as `sdd-superpowers:<name>` | Matched by both the matcher and the in-script filter (AC-9.3) |

## Open Questions

None. All decisions are recorded in the PRD and ADRs 032-lean-skill-format, 032-sdd-cli and 032-agent-dispatch-briefs.

## Out of Scope (Future Considerations)

- 033 `sdd-retro`, which mines `progress.md` across specs.
- A behaviour eval suite using `claude plugin eval`.
- The `sdd integrate`, `wave-check`, `check-branch` and `check-commit` subcommands.
- Rewriting the legacy 030 `progress.md` into the 031 grammar.

## Changelog

| Version | Date | Change and reason |
|---|---|---|
| 1.0.0 | 2026-12-04 | Approved. |
| 1.1.0 | 2026-12-05 | MINOR: the report path in the Brief Output Format and dispatch shape is relative to the implementer's working root (AC-6.1, AC-6.5). Coverage run C6 showed that a worktree-isolated agent cannot write to the main checkout's `.sdd/`. |
