# Parallel Mode

The controller never implements here; every task goes to an `implementer` agent via [dispatch.md](dispatch.md).

## Before the first dispatch

Scan `plan.md` once. Look for tasks that contradict each other or the Global Constraints, and for pairs of tasks sharing a file or interface. Record findings as todos. A conflict gets a `Ruling:` before Task 1.

Read `git log --oneline`: a task whose heading appears in a commit message is already complete; skip it.

## Per wave

1. Wave check: the tasks' file sets are pairwise disjoint, and each consumes only interfaces committed in an earlier wave. Append the `Wave <n>: check` line.
2. Check fails or cannot be confirmed: run those tasks one at a time in place and write a `Ruling:`. Never invent concurrency.
3. Wave 0 and single-task waves: run in place on the feature branch, with no worktree.
4. 2 or more tasks passing the check: dispatch all of them in ONE message, one `implementer` each with `isolation: "worktree"`.

## Worktrees and base SHA

The harness may create the worktree from the default branch, not the feature HEAD. The implementer therefore runs `git reset --hard <base-sha>` on its own empty task branch; if that is refused it reports BLOCKED, and you re-dispatch with context or run the task in place with a `Ruling:`.

If worktree creation is denied, run the wave sequentially in place and write a `Ruling:`.

## Integration

After a wave reports, integrate in plan task order:

1. One commit: cherry-pick it onto the feature branch.
2. Several commits: rebase the range onto the feature branch, then `git merge --ff-only <task-branch>`.
3. Read the report if needed from `<worktree>/<report path>`, delete it, then `git worktree remove <path>` and delete the task branch. Never `--force`; a refused removal follows the worktree cleanup in `sdd-superpowers:finishing-a-development-branch`.
4. Run the full suite. Green between integrations means the integrated task's tests pass and no earlier passing test fails; Wave 0 tests of tasks not yet integrated may stay red.
5. Append the `Task` line.

History stays linear, with no merge commits and each task's commits individual. At wave end run the full suite; every test the wave owns must pass before appending `Wave <n>: complete`.

### Progress lines

Append each with `sdd progress add <spec-dir> "<line>"`. The controller alone writes them.

- `Phase: execute — started — <date>`: on entry; duplicates follow `sdd-superpowers:sdd-workflow` progress rules.
- `Wave <n>: check — files disjoint: <yes|no>; deps earlier-wave: <yes|no>`
- `Wave <n>: complete — <detail>`
- `Task <task-id>: complete — commits <sha>..<sha> — tests: <result>`: copy the result from a run in this session.
- `Ruling: <decision> — <why> — <cost if wrong>`: before the ruled action takes effect.
- `BLOCKED: <task-id> — <cause> — <action taken>`
- `Finding: <summary> — <deferred|noted>`: for an out-of-scope issue.
- `Phase: execute — complete — <date>`: only after verification passes.
