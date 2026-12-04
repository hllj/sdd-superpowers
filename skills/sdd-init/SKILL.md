---
name: sdd-init
description: Use when starting a new project that has no CLAUDE.md and no docs/specs/ directory
---

# SDD Init

## Steps

1. Confirm `CLAUDE.md` and `docs/specs/` are both absent; if either exists, stop and return to `sdd-superpowers:sdd-workflow`.
2. Detect the stack silently: language, framework, package manager, test framework, directory layout.
3. Run the Mission Charter as chat questions, one at a time, with concrete options where they exist ([steps.md](references/steps.md)).
4. Draft `foundation.md` from its template, show it, and write it only after the user approves.
5. Write each remaining artifact from `templates/` to its target path, filling placeholders from detection and leaving `[Edit to match reality]` where nothing was detected. Propose `coverage-command` and `coverage-format` for the stack and have the user confirm them.
6. Ask the four git-convention questions one at a time and write `docs/git-convention.md`.
7. Create `docs/specs/.gitkeep` and `.claude/memory/MEMORY.md`, and add a `.sdd/` line to `.gitignore` when absent.
8. Generate the root `CLAUDE.md` with the built-in `init` skill, then write `.claude/CLAUDE.md` from `claude-md.md`.
9. Commit only the files written, then return to `sdd-superpowers:sdd-workflow` with the user's original request.

## Gates

- No feature spec, plan or code until the foundation is approved and the scaffold is written.
- Never overwrite an existing `CLAUDE.md`, `.claude/CLAUDE.md` or `foundation.md` without the user's explicit choice.
- Every file written matches a template; never write `.claude/settings.json`.

## References

- [steps.md](references/steps.md) — read for the Mission Charter questions, the template-to-path table and the git-convention questions.
