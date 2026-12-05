# Init steps

## Mission Charter

Ask one chat question per turn and wait for the answer.

1. Mission: what does this project exist to do, and who does it serve?
2. Non-negotiables: 1 to 3 things the team never compromises on.
3. Failure modes: what a bad outcome looks like. Skip when the user asked for a fast init.
4. Amendment: offer "Document rationale, get team approval, check backwards compatibility (recommended)" or custom.

An unanswerable question is marked `[NEEDS CLARIFICATION]` in the foundation draft; init continues.

State Q2 and Q3 as positive invariants, 3 to 5 principles in total. Keep SDD methodology rules (TDD, library-first, CLI mandate) out of the foundation.

## Template to path

| Template | Written to |
|----------|------------|
| `foundation.md` | `.claude/memory/foundation.md` |
| `tech-stack.md`, `test-strategy.md`, `conventions.md`, `team-practices.md` | `.claude/memory/steering/<same name>` |
| `integrations.md` | `.claude/integrations.md` |
| `MEMORY.md` | `.claude/memory/MEMORY.md` |
| `claude-md.md` | `.claude/CLAUDE.md` |
| `git-convention.md` | `docs/git-convention.md` |

`integrations.md` stays empty; `sdd-superpowers:sdd-integrations` fills it later.

## Coverage suggestions

| Stack | `coverage-command` | `coverage-format` |
|-------|--------------------|-------------------|
| C/C++ | `gcovr --branches --json-summary coverage.json` | `gcovr-json` |
| Python | `pytest --cov --cov-branch --cov-report=xml` | `cobertura` |
| JS/TS | `c8 --reporter=lcov <test cmd>` | `lcov` |
| Go, Bash | `none` | `unsupported` |

## Existing `.claude/CLAUDE.md`

Without the `<!-- sdd-init: generated -->` sentinel, show the template and ask: overwrite, append below, or skip. With the sentinel, skip.

## Git convention questions

Ask one at a time; defaults in parentheses.

1. Branch pattern: `NNN-slug`, `feat/NNN-slug` or `feat/TICKET-slug`.
2. Ticket prefix, if an issue tracker is used (none).
3. Commit format (Conventional Commits: `<type>(<scope>): <message>`).
4. Allowed types (feat, fix, docs, chore, refactor, test).

Derive `branch_pattern` as a POSIX regex: `NNN-slug` is `^[0-9]+-[a-z0-9-]+$`; the prefixed forms add `(feat|fix|docs|chore|refactor|test)/` and, for tickets, `[A-Z]+-[0-9]+-`. Show a custom pattern's regex for confirmation.

Hooks find a spec from `NNN-slug`, `<type>/NNN-slug` or `<type>/TICKET-slug` (the slug must equal the spec's). With a custom pattern, say they get no spec context and the merge hook cannot check it.

## Aborting

Leaving before the first write leaves no files. After the first write, finish the scaffold without pausing, except for the existing-`.claude/CLAUDE.md` choice.
