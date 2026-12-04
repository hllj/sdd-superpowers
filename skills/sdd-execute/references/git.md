# Git: Commits and Worktrees

## Commit convention

1. Read `docs/git-convention.md` (frontmatter `branch_pattern`, `commit_format`, `allowed_types`).
2. If it is missing and the project has no `CLAUDE.md`, stop and go to `sdd-superpowers:sdd-init`. If the project has one, use Conventional Commits, `<type>(<scope>): <message>`, with types feat, fix, docs, chore, refactor, test.
3. Put the task heading in the message, for example `feat(032): add brief command (Task T3: Brief)`.
4. Stage named files only. Never `git add -A` or `git add .`, which sweep in unrelated or sensitive files.
5. Run `git status` first; stop on conflict markers.
6. A failing commit hook means fix its cause. Never `--no-verify`, and never force-push main/master.
7. Confirm with `git log --oneline -1` and report the SHA.

The merge commit message belongs to `sdd-superpowers:finishing-a-development-branch`.

## Worktree setup

Only when isolation is needed and the harness is not already providing it.

1. Already in a linked worktree (`git rev-parse --git-dir` differs from `--git-common-dir`, and this is not a submodule): use it.
2. Prefer a native tool such as `EnterWorktree`. Do not run `git worktree add` when one exists.
3. Otherwise use `.worktrees/` at the project root, and confirm it is gitignored before creating anything. If it is not, add it to `.gitignore` and commit that first.
4. Create it with `git worktree add .worktrees/<name> -b <branch>`, run project setup, and run the suite as the baseline.
5. If the sandbox denies creation, continue in place and write a `Ruling:`.
6. Removal is never forced; cleanup after the merge belongs to `sdd-superpowers:finishing-a-development-branch`.
