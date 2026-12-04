# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

This is a Claude Code plugin — skills are Markdown, hooks are Bash. There is no build step or package manager; "testing" this repo means running the hook test suite and validating skill/config structure.

```bash
# Run the full hook test suite (all tests/hooks/test_*.sh)
bash tests/hooks/run_all.sh

# Run a single hook test
bash tests/hooks/test_stop.sh

# Lint skill structure (SKILL.md ≤500 lines, required <examples> blocks, Phase 1 example-count rules)
bash tests/016-verify-skill-structure.sh

# Validate JSON config files (must be strict JSON — no trailing commas/comments)
jq . hooks/hooks.json
jq . .claude-plugin/plugin.json
jq . .claude-plugin/marketplace.json

# Shell-lint a hook script (if shellcheck is installed)
shellcheck --severity=warning scripts/hooks/<script>.sh
```

Each `tests/hooks/test_*.sh` sources `tests/hooks/helpers.sh` for assertions and must end by calling `summarize`; JSON fixtures live in `tests/hooks/fixtures/`, never inlined.

## Architecture

**Plugin anatomy:** `.claude-plugin/plugin.json` and `marketplace.json` declare the plugin; `skills/*/SKILL.md` are the loadable skill instructions (plus `agents/code-reviewer.md`); `hooks/hooks.json` registers lifecycle hooks that shell out to scripts in `scripts/hooks/`, with shared detection logic in `scripts/hooks/lib/detect-active-spec.sh`. All hook and skill paths use `${CLAUDE_PLUGIN_ROOT}` rather than hardcoded paths.

**Hook lifecycle** (see `hooks/hooks.json` and `scripts/hooks/`): every hook first calls `detect_sdd_project` and no-ops outside a project with a `docs/specs/` tree.
- `SessionStart` → `session-start.sh` injects `foundation.md`, `MEMORY.md`, and the active spec into context. It also injects the active spec's `progress.md` (an append-only lifecycle log at `docs/specs/NNN/progress.md`: phase transitions, rulings, handoff) so a new session resumes where the last stopped.
- `PreToolUse` on `Write` → `pre-write-plan-gate.sh` blocks writing `plan.md` unless a sibling `spec.md` has `Status: Approved`; `pre-write-edit-state.sh` (also on `Edit`) records that a write happened this session.
- `PostToolUse` on `Write` → `post-write-memory-validate.sh` checks memory files have valid frontmatter and an index entry in `MEMORY.md`.
- `SubagentStart` → `subagent-start.sh` injects the active spec into dispatched subagents, which otherwise start cold. It also injects the current phase and handoff from `progress.md`.
- `PreToolUse` on `Bash` → `pre-bash-merge-evidence-gate.sh` blocks `git merge` of a feature branch into main unless its spec's `evidence.md` has the exact line `**Status:** PASS`.
- `Stop` → `stop.sh` emits an end-of-session reminder (session-wrap, verification) only if files were written this session. It also reminds the agent to write a handoff into `progress.md` via `session-wrap`.

**SDD skill lifecycle:** `sdd-workflow` (entry point for every conversation) classifies the work as spike, bounded, or architectural and routes to `sdd-init` (bootstraps a new project's foundation/steering/rules) or the feature pipeline: `sdd-brainstorm`/`sdd-specify` (pinned to opus; the `spec-challenger` agent attacks the spec) → `sdd-plan` (contract-level plan, organised in waves) → `sdd-execute` (Parallel mode: waves of sonnet `implementer` agents in isolated worktrees, each invoking `test-driven-development`; or Native mode, controller implements directly) → `sdd-review` (single opus review via `code-reviewer`, writes `evidence.md`) → `finishing-a-development-branch` (evidence gate before merge). Mid-flight spec changes go through `sdd-spec-update`. Agents live in `agents/`: `implementer.md` (sonnet), `spec-challenger.md` (opus), `code-reviewer.md` (opus).

**Three-tier memory**, all under `.claude/memory/`: `foundation.md` (mission + principles, loaded every session), `steering/*.md` (tech-stack/test-strategy/conventions/team-practices — each has a `loaded-by` frontmatter field naming which skills pull it in), and `MEMORY.md` (index of ad hoc memory entries). This repo dogfoods the plugin on itself — its own `.claude/memory/` and `docs/specs/` are real SDD artifacts, not fixtures.

See `.claude/CLAUDE.md` for SDD workflow configuration (when to invoke the SDD skills, memory conventions, and the four hard gates).
