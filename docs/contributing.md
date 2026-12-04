# Contributing to SDD Superpowers

This guide is for developers working on the sdd-superpowers plugin itself.
For using the plugin in your own project, see `CLAUDE.md`.

## What Is SDD?

SDD inverts the traditional relationship between specs and code. Instead of writing code and hoping it matches intent, you write precise specifications first, then generate code from them. The spec is the authoritative artifact; code is its expression in a particular language and framework.

Key principles:
- **Specifications as lingua franca** — PRD, specification, and implementation plan are the primary artifacts
- **Executable specifications** — specs are precise enough to generate working, testable code
- **Test-first always** — no implementation code without a prior failing test
- **Traceability** — every technical decision traces back to a specific requirement
- **Evidence before assertions** — no completion claims without running verification commands

## Skills

13 skills, each with `## Steps` (numbered), `## Gates` (one line per rule) and `## References` (one line per file, saying when to read it). Limits: SKILL.md at most 250 words, the 3 discipline skills at most 300, each `references/*.md` at most 800; `templates/` is exempt. `sdd lint skills` enforces this.

| Skill | When to Use |
|-------|-------------|
| `sdd-workflow` | Start of any conversation: classify work, resume from `progress.md` |
| `sdd-init` | New project: mission charter and steering scaffold |
| `sdd-integrations` | Wiring custom skills into SDD phases |
| `sdd-brainstorm` | Fuzzy idea: dialogue, approaches, prd.md, ADRs |
| `sdd-specify` | Clear idea: spec.md; also mid-flight spec changes |
| `sdd-plan` | Approved spec: contract-level plan in waves |
| `sdd-execute` | Plan exists: parallel implementers in worktrees, or native |
| `sdd-review` | Single opus review writing evidence.md; handles review feedback |
| `finishing-a-development-branch` | Evidence PASS: merge, PR, keep or discard |
| `session-wrap` | End of session: memory, lessons, handoff |
| `test-driven-development` | Every implementation task |
| `systematic-debugging` | Bug or unexpected behavior |
| `verification-before-completion` | Before any completion claim |

## Workflow

```
Idea ──► sdd-brainstorm (if fuzzy) ──► sdd-specify ──► spec.md (user approves)
 │
 ▼
sdd-plan ──► plan.md (waves) ──► sdd-execute ──► implementers in worktrees
 │
 ▼
sdd-review ──► evidence.md (user signs off) ──► finishing-a-development-branch ──► merge or PR
```

## The `sdd` tool

`bin/sdd` is an agent-facing tool: skills call it as a step, and the agent reports results in plain language. Users never type it. Claude Code 2.1.91 or later puts a plugin's `bin/` on PATH. In this repository run it as `bin/sdd`, because the installed plugin cache may be an older version.

Exit codes: 0 success or informational skip, 1 a check failed or a precondition is unmet, 2 usage error. Every failure prints a one-line reason to stderr. `sdd status` and `sdd steering` exit 0 in every non-usage case.

| Subcommand | What it does |
|------------|--------------|
| `sdd status` | Reports the active spec, phase and next step from `progress.md` |
| `sdd new` | Creates the next numbered spec directory and feature branch |
| `sdd progress add` | Appends a validated line to `progress.md` |
| `sdd brief` | Writes the implementer brief for a plan task under `.sdd/` |
| `sdd review-package` | Builds the reviewer's diff package (replaces `scripts/review-package.sh`) |
| `sdd evidence-check` | Checks `evidence.md` reads `**Status:** PASS`, optionally at a ref |
| `sdd steering` | Prints the steering files whose `loaded-by` names the skill |
| `sdd lint` | Lints skills, a plan, memory files or a progress log (`skills`, `plan`, `memory`, `progress`) |

Shared logic lives in `scripts/lib/`; `bin/sdd` only sources it and dispatches. Per-task briefs and reports are working files under `.sdd/`, which is gitignored.

## Tests

```bash
bash tests/hooks/run_all.sh   # tests/hooks/, tests/cli/ and tests/test_structure.sh
bin/sdd lint skills
```

- `tests/hooks/` has one `test_<hook>.sh` per hook script, with fixtures in `tests/hooks/fixtures/`.
- `tests/cli/` has one `test_sdd_<subcommand>.sh` per subcommand, with fixtures in `tests/cli/fixtures/`.
- `tests/test_structure.sh` checks the skill set, shapes, manifests, changelog and docs.

## Directory Structure

```
memory/
  foundation.md   # Project identity — mission and principles. Loaded every session.
  MEMORY.md       # Index of all persistent memory files
  *.md            # Individual memory files (user, feedback, project, reference)
  steering/       # Operational context — loaded by skills when relevant
docs/
  git-convention.md # Branch naming regex, commit format, allowed types
  contributing.md   # This file
  specs/
    001-feature-name/
      prd.md           # Pre-spec product framing + links to ADRs (optional, from sdd-brainstorm)
      spec.md          # Specification — the source of truth
      plan.md          # Implementation plan
      progress.md      # Append-only lifecycle log, rulings, handoff
      evidence.md      # Review evidence (Status: PASS gates merge)
agents/
  implementer.md       # sonnet
  spec-challenger.md   # opus
  code-reviewer.md     # opus
skills/                # 13 skills, each SKILL.md plus references/ and templates/
bin/
  sdd                  # agent-facing CLI dispatcher
scripts/
  lib/                 # shared logic sourced by bin/sdd and the hooks
  hooks/               # hook entry points
tests/
  hooks/  cli/         # hook tests and CLI behaviour tests
  test_structure.sh
.claude/skills/        # repo-local skills, not shipped
```

## Quick Start (for plugin contributors)

1. Describe the change in chat; `sdd-workflow` routes it.
2. Answer questions and approve the spec.
3. The agent plans, builds and reviews, then asks you to sign off on `evidence.md`.
4. Choose merge or PR.
