# ADR-032-sdd-cli: One `bin/sdd` CLI Over a Shared `scripts/lib/`, Used by Skills and Hooks

**Status:** Accepted
**Date:** 2026-12-04
**Feature:** 032-lean-plugin-rewrite

## Context

Several multi-step procedures live in skill prose today. Agents run them by hand, and they break:

- **Progress lines by hand.** Controllers write `progress.md` lines by hand. In 031 the grammar broke twice. The only grammar validator lives in a test file (`tests/hooks/test_progress_contracts.sh`).
- **No owner for setup.** Next-spec-number and directory creation are prose in two skills, and nobody owns branch creation.
- **Evidence check in two places.** The merge hook implements it, and `finishing` repeats it in prose.
- **Steering lookup copied.** The Step 0 lookup is copied into 6 references.
- **Scripts outside the skills.** `scripts/review-package.sh` exists but is invoked through a long path.

Claude Code adds a plugin's `bin/` directory to the Bash tool's PATH while the plugin is enabled. Skills can also inject command output with `` !`cmd` ``. The PRD wants these procedures packaged as commands, so that skills shrink and lessons are encoded in structure.

## Options Considered

### Option A: Keep procedures in prose, add more scripts under `scripts/`

**Pros:** No new entry point.
**Cons:**

- Each skill must spell out long paths.
- There is no single contract surface.
- Logic stays duplicated between hooks and prose.

### Option B: One `bin/sdd` dispatcher over a shared `scripts/lib/` (chosen)

A small Bash dispatcher, under 100 lines, with 8 subcommands:

| Subcommand | Purpose |
|---|---|
| `status` | Current phase and next action |
| `new <slug>` | Next number, spec directory, branch and progress identity |
| `progress add <spec-dir> "<line>"` | Validate a line and append it |
| `brief <plan> <task-id>` | Write one task's brief |
| `review-package …` | Build the review package |
| `evidence-check <spec-dir>` | Check `evidence.md` before merge |
| `steering <skill>` | Print matching steering files |
| `lint [skills\|plan\|memory\|progress]` | Structural checks |

The logic lives in `scripts/lib/*.sh`. Hooks source the same libraries, so each rule has exactly one implementation. Skills call bare `sdd …`.

**Pros:**

- Grammar is validated when a line is written, not afterwards.
- Hooks and skills share one implementation.
- Skills shrink.
- Commands are behaviour-testable.

**Cons:**

- Bare `sdd` depends on Claude Code putting plugin `bin/` on PATH.
- One more interface to keep stable.

### Option C: Several small executables in `bin/` (`sdd-status`, `sdd-new`, …)

**Pros:** No dispatcher.
**Cons:**

- More PATH entries.
- Shared argument and error conventions get duplicated across them.
- Harder to list for users.

## Decision

**We chose Option B.** Validating progress lines at write time fixes 031's recorded Finding. A shared library removes the duplicated logic between hooks and prose. A single dispatcher gives one documented surface that behaviour tests can pin.

Bare `sdd` is used for readability. The README states the minimum Claude Code version that supports plugin `bin/`.

## Consequences

- `scripts/hooks/lib/` moves to `scripts/lib/`.
- `scripts/review-package.sh` is replaced by `sdd review-package`, with the same arguments and output. This is a breaking change for anyone calling the old path.
- `.sdd/` (briefs, reports) is git-ignored. `sdd-init` adds it to `.gitignore`, and this repo adds it too.
- **Output contract.** Every subcommand exits 0 on success. On failure it exits non-zero with a one-line reason on stderr. Output formats are a contract for skills and hooks.
- Adding a subcommand is a MINOR change. Changing a subcommand's arguments or output is a MAJOR change.
- If `bin/` on PATH proves unreliable, skills switch to `${CLAUDE_PLUGIN_ROOT}/bin/sdd`, which is substituted in skill Markdown. No library changes are needed.
