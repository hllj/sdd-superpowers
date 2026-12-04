# Integration Options

## Base branch

Use `git merge-base HEAD main` or `master`, whichever exists. If both fail or the result is doubtful, ask the user which branch this split from.

## Options

Ask as one chat question:

1. Merge back to `<base-branch>` locally
2. Push and create a Pull Request
3. Keep the branch as-is

Do not add explanation and do not offer discard.

### Progress lines

After the choice, for option 1 or 2 only, append `sdd progress add <spec-dir> "Phase: finish — complete — <date>"` and commit it on the feature branch before the evidence check. Option 3 and discard append nothing.

## Execute

1. Merge: check out the base branch, pull, `git merge --no-ff <feature-branch>` with a Conventional Commits message, run the tests again, then delete the feature branch with `git branch -d`. Clean up the worktree.
2. PR: `git push -u origin <feature-branch>`, create the PR against the base branch with the forge's CLI or URL, follow the repo's PR template, and report the URL. Keep the worktree for review feedback.
3. Keep: report the branch name and worktree path. Touch nothing.

## Discard

Only when the user explicitly asks. Show the branch, its commits and the worktree path, and ask them to type `discard`. Accept only that exact word. Then check out the base branch, run `git branch -D <feature-branch>`, and clean up the worktree.

## Worktree cleanup

1. Compare `git rev-parse --git-dir` with `git rev-parse --git-common-dir`; if equal there is no worktree, so skip.
2. Otherwise, for merge and confirmed discard only, run `git worktree remove <path>`.
3. If removal is refused because of uncommitted or untracked files, never use `--force`. List them with `git -C <path> status --porcelain -uall` and ask: commit them, move them into the main repo, or delete them. Carry out the answer, then remove.
