# PRD: Lean Plugin Rewrite (v6.0.0)

**Date:** 2026-12-04
**Feature:** 032-lean-plugin-rewrite

## Problem

sdd-superpowers v5.0.0 works, but it is heavy. That costs context on every invocation and lets rules drift apart.

1. **Too much always-loaded text.**
   - 18 skills hold about 16,000 words in SKILL.md alone.
   - 11 of them sit at the 495–505-word limit, kept there by moving text into `reference.md`.
   - Almost every SKILL.md then marks `reference.md` "REQUIRED READING", so both files load every time.
2. **Ceremony enforced by lint.** `tests/016-verify-skill-structure.sh` requires an `<examples>` block, Constraints, and an Error Handling entry for "User requests gate bypass" in every skill. None of these change a decision.
3. **Duplicated rules that drift.**
   - `sdd-execute`/`subagent-driven-development` and `sdd-review`/`receiving-code-review` state the same rules in two places.
   - The steering Step 0 block is copied into 6 files.
   - Stale references have crept in: "Step 5.4", `Final:` lines, "tasks/phases", a 2-field Ruling template.
   - One duty has no owner: nobody creates the feature branch.
4. **Procedures as prose.**
   - Agents assemble next-number, progress lines, evidence checks and steering lookups by hand.
   - Progress-line grammar broke twice in 031, and the only validator lives in a test.
5. **Loose agent contracts.**
   - `spec-challenger` claims to be read-only but has Write/Edit.
   - `code-reviewer` carries upstream's generic prompt.
   - Implementer reports are unbounded.
   - SubagentStart injects SDD context into every subagent.
6. **Bundled weight users don't need.**
   - `writing-skills` (about 13k words with its references) is for plugin authors.
   - The `test-pressure-*` files are unreferenced.
   - The brainstorm visual companion is a Node web server (about 1,400 lines).
   - `sdd-init` writes a `.claude/settings.json` whose keys Claude Code does not recognise, and its reference contradicts itself.
7. **Tests lock wording, not behaviour.**
   - About 150 assertions in `test_pipeline_contracts.sh` and `test_progress_contracts.sh` grep exact skill prose.
   - Any rewrite turns them red.
   - The 031 lesson "prose-grep tests miss behaviour" recorded that they do not prove behaviour.

## Users & Context

**Primary users:** Claude, in three roles:

- the main session following the SDD pipeline;
- dispatched agents: `implementer`, `spec-challenger`, `code-reviewer`;
- hooks that inject context or gate actions.

**Secondary users:**

- SDD practitioners who read skills, approve gates and install the plugin;
- plugin contributors.

**Touches:**

- every `skills/*`;
- `agents/*`;
- `scripts/hooks/*`, `scripts/hooks/lib/*`, `scripts/review-package.sh`;
- `hooks/hooks.json`;
- new `bin/sdd` and `scripts/lib/`;
- `tests/`;
- `.claude/rules/skill-writing.md`, `.claude/skills/` (new, repo-local);
- `README.md`, `CLAUDE.md`, `docs/contributing.md`, `CHANGELOG.md`, the plugin manifests.

**Inspiration:**

- poteto's pstack: minimal skills, "keep only prose that changes a decision", lessons encoded in structure.
- superpowers 6.4.1: task briefs, report files, short replies, explicit models.

**Kept unchanged — the SDD core:**

- spike/bounded/architectural classification;
- brainstorm/specify → plan → execute → review → finish;
- the four hard gates;
- the 031 `progress.md` grammar and resume behaviour;
- Parallel waves in worktrees;
- one final review with one fix pass;
- the evidence-gated merge.

## Goals

### Skills: 13, lean

| Skill | Absorbs |
|---|---|
| `sdd-workflow` | — |
| `sdd-init` | — |
| `sdd-integrations` | — |
| `sdd-brainstorm` | — |
| `sdd-specify` | `sdd-spec-update` |
| `sdd-plan` | — |
| `sdd-execute` | `subagent-driven-development`, plus the worktree and commit parts of `using-git` |
| `sdd-review` | `receiving-code-review` |
| `finishing-a-development-branch` | the merge and cleanup parts of `using-git` |
| `session-wrap` | — |
| `test-driven-development` | — |
| `systematic-debugging` | — |
| `verification-before-completion` | — |

- `writing-skills` moves to this repo's `.claude/skills/writing-skills/`. It is trimmed and no longer shipped.

**SKILL.md shape**, aiming for 150–250 words with a hard limit of 250 (300 for the three discipline skills):

- frontmatter: `name`, a "Use when…" `description`, and `model`/`effort` only where pinned;
- one H1;
- `## Steps`, a numbered list;
- `## Gates`, one line per hard rule;
- `## References`, one line per file saying when to read it.

There are no `<examples>`, When to Use, Constraints or Error Handling sections, and no blanket REQUIRED READING.

**Supporting files:**

- `references/*.md`: small topic files, read on demand, with a hard limit of 800 words each.
- `templates/`: artifacts.

**Rule placement:**

- Every rule is stated in exactly one place.
- Other skills refer to it by skill name.

**Skill-specific changes:**

- **Discipline skills** (`test-driven-development`, `systematic-debugging`, `verification-before-completion`):
  - SKILL.md keeps the Iron Law, the core steps and a short Red-flags list, within the 300-word discipline limit.
  - Rationalization tables and long examples move to references.
  - `test-pressure-*.md` and `test-academic.md` are deleted.
- **`sdd-brainstorm`:**
  - The visual companion server and its scripts are removed.
  - A new `references/visual-mockups.md` keeps the idea: when a question is about UI or layout, show mockups inline with Claude Code's own rendering (inline HTML/SVG widgets or artifacts) and brainstorm against them.
- **`sdd-init`:**
  - Steps are a lean list.
  - Every scaffolded file becomes a real file under `skills/sdd-init/templates/`.
  - It no longer writes `.claude/settings.json`, and drops the pre-017 legacy-migration checks.
  - It now creates `MEMORY.md` and adds `.sdd/` to `.gitignore`.
  - Its internal contradictions are resolved.
- **`sdd-specify`:**
  - Owns both creation and PATCH/MINOR/MAJOR changes.
  - Each mode has its own reference file.
  - Spec changes still write a `Ruling: spec …` progress line and no `Phase:` line.
- **Branch creation** has one owner: `sdd new <slug>` (see below). `sdd-brainstorm` and `sdd-specify` call it.

### CLI: `bin/sdd`

`bin/sdd` is a Bash dispatcher of under 100 lines.

- **Location of logic.** All logic lives in `scripts/lib/*.sh`, which moves from `scripts/hooks/lib/`. The CLI and the hooks share these libraries.
- **How it is called.** Skills call it as bare `sdd`, because plugin `bin/` is on the Bash tool's PATH.
- **Exit codes.** Every subcommand exits 0 on success. On failure it exits non-zero with a one-line reason on stderr.

| Command | Contract |
|---|---|
| `sdd status` | Prints:<br>• the active spec directory;<br>• the last `Phase:` line, or `Phase: none`;<br>• the last `Handoff:` line, marked stale when it comes before the last Phase line;<br>• the next skill from the 031 Resume Table.<br>`sdd-workflow` injects it with `` !`sdd status` ``. SessionStart reuses the same library function. |
| `sdd new <slug>` | Picks the next free `NNN`, creates `docs/specs/NNN-slug/` and writes the `progress.md` identity line. On main/master it creates and switches to branch `NNN-slug`. On any other branch it stays on the current branch and warns on stderr when the branch name is not `NNN-slug`. Prints the spec directory. |
| `sdd progress add <spec-dir> "<line>"` | Validates the line against the 031 grammar. On a bad prefix, missing field or stray ` — ` in free text it exits non-zero with the reason and appends nothing. When the last Phase line is already the same `started`, it skips without error. Otherwise it appends the line. |
| `sdd brief <plan> <task-id>` | Writes `<main-repo-root>/.sdd/briefs/<task-id>.md` with the plan's Global Constraints and that task's section verbatim, then prints the absolute path. The main repo root is resolved with `git rev-parse --git-common-dir`, so a run inside a worktree still writes to the main checkout's `.sdd/`. Exits non-zero if the task is not found. |
| `sdd review-package <spec-dir> <base> <head> [coverage-file]` | Same arguments and output as today's `scripts/review-package.sh`, which is removed. |
| `sdd evidence-check <spec-dir>` | Exits 0 only when `evidence.md` has the exact line `**Status:** PASS`. Otherwise it names what is missing. The merge hook and `finishing` both use it. |
| `sdd steering <skill>` | Prints every `.claude/memory/steering/*.md` whose `loaded-by` names `<skill>`. Prints nothing if there are none. Replaces the 6 copied Step 0 blocks. |
| `sdd lint skills` | Checks every SKILL.md: frontmatter (`name`, a "Use when…" `description`, under 1024 chars), one H1, the presence of `## Steps`/`## Gates`, the word limit, relative links that resolve, and `sdd-superpowers:<name>` references that name existing skills. |
| `sdd lint plan <file>` | Checks plan task fields, no code fences outside Wave 0, and Review Focus ≤5. |
| `sdd lint memory <file>` | Checks memory frontmatter and the `MEMORY.md` index entry. |
| `sdd lint progress <file>` | Checks every line against the grammar. |

`.sdd/` holds briefs and reports. It is git-ignored and sits at the main repo root. Dispatches always pass absolute brief and report paths, because a worktree agent's cwd has no `.sdd/`.

`lint` counts as one subcommand with four targets, so the CLI has 8 subcommands in total.

### Agents and dispatch

**Agent files**

| Agent | `model` | Tools | Notes |
|---|---|---|---|
| `implementer` | sonnet | `disallowedTools: Agent` | Reads the brief first. Writes the full report to the given report path. Replies in ≤15 lines: Status, commits, a one-line test result, concerns, report path. |
| `spec-challenger` | opus | `tools: Read, Grep, Glob` | — |
| `code-reviewer` | opus | `tools: Read, Grep, Glob, Bash` | The body is rewritten around the review package (see below). The description is one "Use when…" line. |

The rewritten `code-reviewer` body:

1. Re-run the tests and coverage.
2. Produce the AC→test matrix.
3. Give a verdict for each Review Focus item.
4. List findings graded Critical, Important or Minor.
5. List uncovered changed branches.
6. End with a "Declined to judge" list.

**Dispatch shape**

The shape is defined once, in `sdd-execute/references/dispatch.md`. Each dispatch contains:

- one line of context;
- `Read first: <absolute path>/.sdd/briefs/<task>.md`;
- only the prior decisions this task consumes;
- the worktree path and base SHA;
- the absolute report path;
- the ≤15-line reply contract.

Dispatch rules:

- Prior task history is never pasted in.
- The model comes from the agent file.
- After a second failure, re-dispatch with `model: opus`.

**PRD reviewer.** It stays an inline general-purpose template, now with `model: sonnet`.

**SubagentStart** gets the matcher `implementer|spec-challenger|code-reviewer`. Plugin agents may report their type as `sdd-superpowers:implementer`; the unanchored regex matches both forms, and the test covers both.

### Hooks

All 8 hooks stay with unchanged behaviour. Their internals are simplified:

- Every hook sources `scripts/lib/`.
- The session-start progress section comes from the same function as `sdd status`.
- `pre-bash-merge-evidence-gate` moves its tokenizer into `scripts/lib/shell-words.sh`, which keeps catching `cd x && git merge feat`. It calls the evidence check from the library, which brings the hook to about 40 lines.
- `post-write-memory-validate` delegates to the `sdd lint memory` library function.

Every hook test case in the files that remain passes unchanged, apart from path updates for the moved library. The removed test files listed under Tests are excluded from this claim.

### Tests

**Removed:**

- `tests/hooks/test_pipeline_contracts.sh`;
- `tests/hooks/test_progress_contracts.sh`;
- `tests/016-verify-skill-structure.sh`;
- `tests/hooks/test_skill_structure_016.sh`.

**Added:**

- `tests/cli/test_sdd_<command>.sh`: a behaviour test for each command. `tests/hooks/test_review_package.sh` moves to `tests/cli/test_sdd_review_package.sh`. They carry over:
  - the progress grammar good/bad fixtures;
  - the Resume Table mapping as `sdd status` cases;
  - the `review-package` cases.
- `sdd lint skills` runs inside `run_all.sh`.

**Preserved** as lint or CLI cases:

- model pins in agent and skill frontmatter;
- no reference anywhere to removed skills or files;
- versions equal across `plugin.json` and `marketplace.json`;
- evidence template sections, with the template starting at FAIL;
- the steering `test-strategy` coverage keys;
- every `### Progress lines` template valid under `sdd lint progress`.

**Run command:** `tests/hooks/run_all.sh` runs hook tests, CLI tests and the skill lint.

### Release

- **Version 6.0.0 (MAJOR)**, in both manifests.
- **CHANGELOG `### BREAKING`:**
  - removed or merged skills: `subagent-driven-development`, `receiving-code-review`, `sdd-spec-update`, `using-git`, `writing-skills`;
  - `scripts/review-package.sh` → `sdd review-package`;
  - `sdd-init` no longer writes `.claude/settings.json`;
  - the visual companion server is removed.
- **Docs:**
  - README states the minimum Claude Code version that supports plugin `bin/`;
  - `CLAUDE.md` and `docs/contributing.md` describe the new layout and commands;
  - `.claude/rules/skill-writing.md` is rewritten for the new shape.

## Non-Goals

- No change to the SDD pipeline, the phases, the four hard gates, or the classification paths.
- No change to the 031 `progress.md` grammar or Resume Table.
- No new hooks, and no removed hooks.
- No `sdd-retro` (feature 033).
- No eval suite (`claude plugin eval`). That is deferred.
- No CLI subcommands beyond the eight listed. In particular, no `integrate`, `wave-check`, `check-branch` or `check-commit`. Those stay in skill prose.
- No rewrite of historical specs, ADRs or lessons.

## Success Criteria

**Skill size and shape**

- `sdd lint skills` passes for all 13 shipped skills.
- Each SKILL.md is ≤250 words, with discipline skills ≤300.
- The total SKILL.md word count is ≤4,000, down from about 16,000.
- No shipped reference file exceeds 800 words. `templates/` is exempt.

**Removed material**

- `skills/` contains none of:
  - `subagent-driven-development`;
  - `receiving-code-review`;
  - `sdd-spec-update`;
  - `using-git`;
  - `writing-skills`;
  - `sdd-brainstorm/scripts/`;
  - `test-pressure-*`.
- A grep finds no reference to these names in `skills/`, `agents/`, `scripts/`, `hooks/`, `bin/`, `README.md` or `docs/contributing.md`. CHANGELOG is exempt.
- `.claude/skills/writing-skills/SKILL.md` exists.

**Rule placement**

- Each of these rules appears in exactly one shipped file, checked by grep:
  - the progress re-entry and duplicate-`started` rules;
  - the dispatch shape;
  - the evidence PASS condition;
  - the steering lookup.

**CLI**

- Every `bin/sdd` subcommand has a passing behaviour test, with at least one negative case each.
- `sdd progress add` rejects the 031 `progress_bad_line.md` fixture line and appends nothing.

**Agents**

- `agents/spec-challenger.md` declares `tools: Read, Grep, Glob`.
- `agents/code-reviewer.md` declares `tools: Read, Grep, Glob, Bash` and a single-line description.
- `agents/implementer.md` declares `disallowedTools: Agent` and the ≤15-line reply contract.

**Hooks**

- `hooks/hooks.json` gives SubagentStart the matcher `implementer|spec-challenger|code-reviewer`.
- A test shows no output for agent type `Explore`.
- All existing hook test cases pass.

**Build checks**

- `bash tests/hooks/run_all.sh` passes.
- `jq .` passes on the 3 JSON configs.
- `shellcheck --severity=warning` passes on `bin/sdd` and `scripts/lib/*.sh`, when shellcheck is installed.

**Dogfood**

- This feature's own `progress.md` lines are written with `sdd progress add` once that command exists. Earlier lines are hand-written. `sdd lint progress` passes on the whole file.
- A fresh session on this branch shows the phase and next action from `sdd status`.

## Architecture Decisions

- [Lean skill format and consolidation](../../adr/032-lean-skill-format.md) — 13 skills, each a 150–250-word SKILL.md with the Steps/Gates/References shape and on-demand references. 5 skills are merged or moved out; MAJOR bump.
- [The `sdd` CLI](../../adr/032-sdd-cli.md) — one `bin/sdd` dispatcher with 8 subcommands over a shared `scripts/lib/` used by both skills and hooks. Progress grammar is validated at write time. Skills call bare `sdd`.
- [Agent dispatch with briefs](../../adr/032-agent-dispatch-briefs.md) — keep the 3 named agents, with tools pinned in frontmatter. Dispatch sends a brief path and a report path, and the reply is at most 15 lines. SubagentStart matches only SDD agents.

Inline decisions (not ADR-worthy):

- **Hooks:** keep all 8 with unchanged behaviour, chosen by the user over removing 4. Only the internals are simplified.
- **Tests:** structural lint plus CLI behaviour tests replace the prose-grep tests. The user chose this over updating the greps or adding evals.
- **Rollout:** a single feature and a single release (6.0.0). `sdd-retro` is renumbered to 033.
- **Branch:** 032 is stacked on `031-per-spec-progress-handoff` while PR #64 is open. It is rebased onto master after #64 merges.
- **CLI implementation:** Bash, matching the rest of the plugin. No new runtime dependency beyond `jq` and the standard Unix tools.

## Out of Scope

**Discussed and rejected:**

- Keeping 18 skills and only trimming them.
- A pstack-style router with principle leaves.
- Merging down to about 10 skills (folding brainstorm into specify, or verification into every phase).
- Replacing named agents with inline templates.
- Removing the `pre-write-edit-state`+`stop`, `post-write-memory-validate` or `sdd-integrations` hooks.
- The CLI options "Core 8 + git helpers" and "Minimal 4".
- Keeping the visual companion server.
- Shipping `writing-skills`.
- Three separate features with three version bumps.

**Deferred:**

- 033 `sdd-retro`.
- A behaviour eval suite.
- `sdd integrate`, `wave-check` and the branch/commit check subcommands.
