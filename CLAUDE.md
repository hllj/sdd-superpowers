# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

This is a Claude Code plugin — skills are Markdown, hooks are Bash. There is no build step or package manager; "testing" this repo means running the hook test suite and validating skill/config structure.

```bash
# Run the full suite (tests/hooks/test_*.sh, tests/cli/test_*.sh, tests/test_structure.sh)
bash tests/hooks/run_all.sh

# Run a single hook test
bash tests/hooks/test_stop.sh

# Lint skill structure (Steps/Gates/References shape, SKILL.md <=250 words, discipline skills <=300, references <=800)
bin/sdd lint skills

# Validate JSON config files (must be strict JSON — no trailing commas/comments)
jq . hooks/hooks.json
jq . .claude-plugin/plugin.json
jq . .claude-plugin/marketplace.json

# Shell-lint a hook script (if shellcheck is installed)
shellcheck --severity=warning scripts/hooks/<script>.sh
```

Each `tests/hooks/test_*.sh` sources `tests/hooks/helpers.sh` for assertions and must end by calling `summarize`; JSON fixtures live in `tests/hooks/fixtures/`, never inlined. `tests/cli/` holds one behaviour test per `bin/sdd` subcommand, with fixtures in `tests/cli/fixtures/`.

## Architecture

**Plugin anatomy:** `.claude-plugin/plugin.json` and `marketplace.json` declare the plugin; `skills/*/SKILL.md` are the loadable skill instructions (plus `agents/code-reviewer.md`); `hooks/hooks.json` registers lifecycle hooks that shell out to scripts in `scripts/hooks/`, with shared logic in `scripts/lib/` (detection, progress grammar, evidence checks, lint). `bin/sdd` is the agent-facing CLI (`status`, `new`, `progress add`, `brief`, `review-package`, `evidence-check`, `steering`, `lint`) over `scripts/lib/`; skills call it as a tool and users never type it. All hook and skill paths use `${CLAUDE_PLUGIN_ROOT}` rather than hardcoded paths.

**Hook lifecycle** (see `hooks/hooks.json` and `scripts/hooks/`): every hook first calls `detect_sdd_project` and no-ops outside a project with a `docs/specs/` tree.
- `SessionStart` → `session-start.sh` injects `foundation.md`, `MEMORY.md`, and the active spec into context. It also injects the active spec's `progress.md` (an append-only lifecycle log at `docs/specs/NNN/progress.md`: phase transitions, rulings, handoff) so a new session resumes where the last stopped.
- `PreToolUse` on `Write` and `Edit` → `pre-write-plan-gate.sh` blocks writing `plan.md` unless a sibling `spec.md` has `Status: Approved`; `pre-write-edit-state.sh` records that a write happened this session.
- `PostToolUse` on `Write` → `post-write-memory-validate.sh` checks memory files have valid frontmatter and an index entry in `MEMORY.md`.
- `SubagentStart` → `subagent-start.sh` injects the active spec, current phase and handoff from `progress.md` into `implementer`, `spec-challenger` and `code-reviewer` subagents only, which otherwise start cold.
- `PreToolUse` on `Bash` → `pre-bash-merge-evidence-gate.sh` blocks `git merge` of a feature branch into main unless its spec's `evidence.md` has the exact line `**Status:** PASS`.
- `Stop` → `stop.sh` sends a reminder (session-wrap, verification) that reaches the agent through `additionalContext`, once per session, only if files were written. Running `session-wrap` through the `Skill` tool settles it. With unfinished progress it also asks for a handoff in `progress.md`.

**SDD skill lifecycle:** 13 skills, each shaped as `## Steps` (numbered), `## Gates` (one line per rule) and `## References`, with word limits enforced by `bin/sdd lint skills`. `sdd-workflow` (entry point for every conversation) classifies the work as spike, bounded, or architectural and routes to `sdd-init` or the feature pipeline: `sdd-brainstorm`/`sdd-specify` (pinned to opus; `spec-challenger` attacks the spec; `sdd-specify` also handles mid-flight spec changes) → `sdd-plan` (contract-level plan in waves, no approval stop) → `sdd-execute` (waves of sonnet `implementer` agents in isolated worktrees, or native implementation; each implementer invokes `test-driven-development`) → `sdd-review` (single opus review via `code-reviewer`, writes `evidence.md`, handles review feedback) → `finishing-a-development-branch` (evidence gate before merge or PR). After spec approval the user stops only at evidence sign-off and the merge/PR choice. Discipline skills: `test-driven-development`, `systematic-debugging`, `verification-before-completion`; `sdd-integrations` and `session-wrap` support the flow. Agents live in `agents/`: `implementer.md` (sonnet), `spec-challenger.md` (opus), `code-reviewer.md` (opus). `writing-skills` is repo-local under `.claude/skills/`.

**Three-tier memory**, all under `.claude/memory/`: `foundation.md` (mission + principles, loaded every session), `steering/*.md` (tech-stack/test-strategy/conventions/team-practices — each has a `loaded-by` frontmatter field naming which skills pull it in), and `MEMORY.md` (index of ad hoc memory entries). This repo dogfoods the plugin on itself — its own `.claude/memory/` and `docs/specs/` are real SDD artifacts, not fixtures.

See `.claude/CLAUDE.md` for SDD workflow configuration (when to invoke the SDD skills, memory conventions, and the four hard gates).
