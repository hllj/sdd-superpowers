# SDD Superpowers

A Claude Code plugin implementing **Specification-Driven Development (SDD)** — a methodology where specifications are the source of truth and code is their generated expression.

Built on the [superpowers](https://github.com/obra/superpowers) framework: skills enforce discipline through hard gates, iron laws, and verification requirements.

## Installation

```bash
# From superpowers-marketplace
/plugin install sdd-superpowers@superpowers-marketplace

# From claude-plugins-official
/plugin install sdd-superpowers
```

## What Is SDD?

SDD inverts the traditional relationship between specs and code. Instead of writing code and hoping it matches intent, you write precise specifications first, then generate code from them. The spec is the authoritative artifact; code is its expression in a particular language and framework.

**Key principles:**
- **Specifications as lingua franca** — PRD, specification, and implementation plan are the primary artifacts
- **Executable specifications** — specs are precise enough to generate working, testable code
- **Test-first always** — no implementation code without a prior failing test
- **Traceability** — every technical decision traces back to a specific requirement
- **Evidence before assertions** — no completion claims without running verification commands

## The Hard Gates

```
NO PLAN without an approved spec
NO CODE without a prior failing test
NO COMPLETION CLAIM without fresh verification evidence
NO MERGE without evidence.md reading PASS
```

## Skills

| Skill | When it runs |
|-------|--------------|
| `sdd-workflow` | Start of any conversation: classifies work as spike, bounded or architectural and resumes from `progress.md` |
| `sdd-init` | New project with no CLAUDE.md or docs/specs/: mission charter and steering scaffold |
| `sdd-integrations` | Wiring custom skills into SDD phases |
| `sdd-brainstorm` | (opus) Fuzzy idea or technical decision: dialogue, 2-3 approaches, `prd.md`, ADRs |
| `sdd-specify` | (opus) Clear idea or existing `prd.md`: `spec.md` challenged by `spec-challenger`; also handles mid-flight spec changes |
| `sdd-plan` | Approved spec: contract-level plan organised in waves |
| `sdd-execute` | Plan exists: waves of sonnet `implementer` agents in worktrees, or native implementation |
| `sdd-review` | Single opus review against spec and plan, writes `evidence.md`, handles review feedback |
| `finishing-a-development-branch` | Evidence reads PASS: merge, PR, keep or discard |
| `session-wrap` | End of session: memory candidates, lessons and a handoff |
| `test-driven-development` | Every implementation task |
| `systematic-debugging` | A bug, failing test or unexpected behavior |
| `verification-before-completion` | Before any completion claim |

| Agent | Model | Role |
|-------|-------|------|
| `implementer` | sonnet | Implements one plan task test-first in its own worktree |
| `spec-challenger` | opus | Attacks a draft spec before approval |
| `code-reviewer` | opus | Single final review against spec and plan |

## Usage

You work in plain chat. The agent runs the pipeline and calls its own tools.

1. **Describe** what you want, as rough or as precise as you like.
2. **Answer questions.** The agent asks for what it cannot decide itself and offers 2-3 approaches when there is a real choice.
3. **Approve the spec.** This is the last point where the agent waits for you before building.
4. **The agent plans, builds and reviews.** It writes the plan, runs implementers in waves, and runs one review. It stops early only on a blocker or a major spec change.
5. **Sign off on the evidence.** You read `evidence.md` and approve it.
6. **Choose merge or PR.** The merge is blocked until the evidence reads PASS.

Progress is logged to `docs/specs/NNN-feature/progress.md`, so a new session picks up where the last one stopped.

## Hooks

SDD Superpowers ships a set of Claude Code hooks — shell scripts that run automatically at specific lifecycle events. They are invisible infrastructure: when everything goes right, you don't notice them. Their job is to enforce the Hard Gates and keep project artifacts in sync without requiring manual discipline.

All hooks are registered in `hooks/hooks.json` and are silent outside SDD projects (directories without a `docs/specs/` tree).

### Why hooks instead of skill instructions?

Skills run only when Claude is asked to invoke them. Hooks run unconditionally, before or after every relevant tool call. This means the gates and reminders cannot be skipped — not by a distracted session, not by a subagent, not by forgetting to invoke the right skill.

### Hook reference

| Event | Script | What it does | Why it exists |
|-------|--------|-------------|---------------|
| `SessionStart` | `session-start.sh` | Injects `memory/foundation.md`, `memory/MEMORY.md`, and the active spec (first 50 lines) into every session's context | Claude would otherwise re-derive project conventions from scratch each session; this ensures it always starts with accurate project state |
| `PreToolUse` → Write on `plan.md` | `pre-write-plan-gate.sh` | Blocks writing `plan.md` unless a `spec.md` exists in the same folder **and** its status is `Approved` | Enforces the hard gate: **NO PLAN without an approved spec** |
| `PreToolUse` → Write or Edit (any file) | `pre-write-edit-state.sh` | Records `had_writes: true` in a per-session temp file | Gives `stop.sh` a signal to emit end-of-session reminders only when files were actually changed — stays silent on read-only sessions |
| `PostToolUse` → Write on `memory/*.md` | `post-write-memory-validate.sh` | Checks that a newly written memory file has valid YAML frontmatter (`name`, `description`, `metadata.type`) and is indexed in `memory/MEMORY.md` | Memory files missing frontmatter or index entries are invisible to future sessions; this catches structural errors immediately |
| `PreToolUse` → Bash `git merge` | `pre-bash-merge-evidence-gate.sh` | Blocks merging a feature branch into main unless its spec's `evidence.md` has the exact line `**Status:** PASS` | Enforces the evidence gate: **NO MERGE without passing review evidence** |
| `SubagentStart` | `subagent-start.sh` | Injects the active spec, current phase and handoff into `implementer`, `spec-challenger` and `code-reviewer` subagents | These agents start cold; without this they have no awareness of the feature or phase |
| `Stop` | `stop.sh` | At session end, if any writes occurred this session, emits a checklist reminder: invoke `session-wrap` to capture learnings, run `verification-before-completion` | Prevents the common failure mode of ending a session without persisting decisions or running final verification |

## Project Context (CLAUDE.md)

When `sdd-init` creates `CLAUDE.md` for a new project, it wires up a three-tier memory architecture loaded automatically each session:

| Tier | Source | What it contains |
|------|--------|-----------------|
| 0 — Identity | `memory/foundation.md` | Mission charter — tech stack, test strategy, conventions, deployment; loaded every session via `SessionStart` hook |
| 1 — Steering | `memory/steering/*.md` | Scoped operational context (e.g. `tech-stack.md`, `test-strategy.md`) loaded silently by the skills that need them |
| 2 — Episodic | `memory/MEMORY.md` + individual files | Persistent decisions, feedback, and project state indexed for future sessions |
| — | `docs/specs/` | All feature specs, plans, progress logs, and evidence |

This ensures Claude always starts with full project context rather than re-deriving conventions from scratch.

## Requirements

- Claude Code 2.1.91 or later: the first version that puts a plugin's `bin/` directory on the Bash tool PATH, which the plugin's `sdd` tool needs.
- [superpowers](https://github.com/obra/superpowers) plugin installed (`/plugin install superpowers@superpowers-marketplace`)

## License

MIT
