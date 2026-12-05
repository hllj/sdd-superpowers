# Contributing to SDD Superpowers

This guide is for work on the plugin itself. For using the plugin, see the [README](../README.md).

## Quickstart

1. Run the suite and lint before and after every change:

   ```bash
   bash tests/hooks/run_all.sh   # hooks, CLI and structure tests; last line must say 0 files failed
   bin/sdd lint skills
   jq . hooks/hooks.json .claude-plugin/plugin.json .claude-plugin/marketplace.json
   ```

2. Try the checkout as a plugin in a scratch project:

   ```bash
   claude --plugin-dir /path/to/sdd-superpowers
   ```

3. Make changes through the SDD flow. This repo dogfoods the plugin, so describe the change in chat and `sdd-workflow` routes it. Its own specs live in `docs/specs/`.

4. Before a release, drive the skills live with the dogfood scripts in `docs/specs/032-lean-plugin-rewrite/dogfood/`:
   - `scripted.sh` runs the CLI checks;
   - `e2e.sh` runs multi-turn headless sessions.

## Architecture

```mermaid
flowchart TB
    U[User in chat] --> CC[Claude Code session]
    CC -->|loads| SK[skills/*/SKILL.md<br/>Steps, Gates, References]
    SK -->|agent step| CLI[bin/sdd]
    SK -->|dispatch| AG[agents/<br/>implementer, spec-challenger, code-reviewer]
    CC -->|lifecycle events| HK[hooks/hooks.json<br/>scripts/hooks/*.sh]
    CLI --> LIB[scripts/lib/*.sh]
    HK --> LIB
    LIB --> FS[(docs/specs, .claude/memory, .sdd)]
```

- **Skills** say what to do.
- **`bin/sdd`** does the fiddly, checkable parts: numbering, progress grammar, briefs and evidence.
- **Hooks** enforce the gates whatever the session does.

The CLI and the hooks share one implementation per rule in `scripts/lib/`.

## Skills

There are 13 skills. Each SKILL.md has YAML frontmatter, one H1, then three sections:

- `## Steps` (numbered);
- `## Gates` (one line per rule);
- `## References` (one line per file, saying when to read it).

| Limit | Words |
|---|---|
| SKILL.md | ≤ 250 |
| `test-driven-development`, `systematic-debugging`, `verification-before-completion` | ≤ 300 |
| each `references/*.md` | ≤ 800 |
| `templates/` | exempt |

Lint (`bin/sdd lint skills`) enforces these limits. The full rules are in `.claude/rules/skill-writing.md`, and the repo-local skill-authoring guide lives in `.claude/skills/`.

Each rule is stated once, in its owning skill. Other skills name the owner. `tests/test_structure.sh` checks this with a keyword per hard gate.

```mermaid
flowchart LR
    WF[sdd-workflow] --> BR[sdd-brainstorm] --> SP[sdd-specify] --> PL[sdd-plan] --> EX[sdd-execute] --> RV[sdd-review] --> FN[finishing] --> SW[session-wrap]
    WF --> SP
    WF --> DB[systematic-debugging]
    EX -.-> TDD[test-driven-development]
    EX -.-> VB[verification-before-completion]
    RV -.-> VB
```

## The `sdd` tool

`bin/sdd` is agent-facing: skills call it as a step, and the agent reports the result in plain language. Users never type it. In this repo, run it as `bin/sdd`, because the installed plugin cache may be older.

Exit codes:

- `0`: success, or an informational skip;
- `1`: a check failed, or a precondition is unmet;
- `2`: a usage error.

Every failure prints a one-line reason to stderr. `sdd status` and `sdd steering` always exit 0, because skills inject them.

| Subcommand | What it does |
|---|---|
| `sdd status` | Active spec, phase, handoff and next skill, from `progress.md` |
| `sdd new` | Next numbered spec directory and feature branch |
| `sdd progress add` | Validates a line against the progress grammar, then appends it |
| `sdd brief` | Writes the implementer brief under `.sdd/` and prints the brief path and a worktree-relative report path |
| `sdd review-package` | Builds the reviewer's diff package |
| `sdd evidence-check` | Checks `evidence.md` reads `**Status:** PASS`, optionally at a ref |
| `sdd steering` | Prints the steering files whose `loaded-by` names the skill |
| `sdd lint` | Lints `skills`, a `plan`, a `memory` file or a `progress` log |

## Tests

| Path | Holds |
|---|---|
| `tests/hooks/test_<hook>.sh` | One per hook script; fixtures in `tests/hooks/fixtures/` |
| `tests/cli/test_sdd_<subcommand>.sh` | One per subcommand; fixtures in `tests/cli/fixtures/` |
| `tests/test_structure.sh` | Skill set and shape, agent pins, manifests, changelog and docs |

Tests check structure and behaviour, never wording. Each test file:

- sources `helpers.sh` first;
- labels every assertion;
- has at least one negative case;
- ends with `summarize`.

## Directory structure

```text
.claude-plugin/        plugin.json, marketplace.json (versions must match)
agents/                implementer (sonnet), spec-challenger (opus), code-reviewer (opus)
bin/sdd                agent-facing CLI dispatcher
hooks/hooks.json       hook registrations, all via ${CLAUDE_PLUGIN_ROOT}
scripts/hooks/         hook entry points
scripts/lib/           shared logic for bin/sdd and the hooks
skills/                13 skills: SKILL.md, references/, templates/
tests/                 hooks/, cli/, test_structure.sh
docs/specs/NNN-slug/   prd.md, spec.md, plan.md, progress.md, evidence.md
docs/adr/              architecture decision records
docs/lessons/          lessons from session-wrap
.claude/memory/        foundation.md, steering/, MEMORY.md (this repo's own memory)
.claude/skills/        repo-local skills, not shipped
```

## Releasing

1. Bump the version in both `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`. Bump MINOR for a new skill, and MAJOR for a breaking hook or skill API change.
2. Add a `CHANGELOG.md` section.
3. Run the suite.
4. Tag the release.
