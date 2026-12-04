# SDD Execute: Full Process Reference

> Complete wave, Native, progress log, and failure-escalation procedure. See [SKILL.md](SKILL.md) for the summary.

## Step 0: Load Steering Context

Scan `.claude/memory/steering/` for `.md` files whose `loaded-by` frontmatter includes `sdd-execute`. Read each matched file and incorporate its content as context before producing any user-facing output. Loading is silent — no announcement to the user.

If `.claude/memory/steering/` does not exist, or no files contain `sdd-execute` in `loaded-by`, proceed without change.

Rescan on every invocation — custom files added after init are discovered automatically.

## Step 1: Verify Starting Baseline

```bash
git branch --show-current
```
If output is `main` or `master`: **STOP**. Ask user to confirm the correct feature branch before any implementation begins.

**Load git convention:** Read `docs/git-convention.md`.
- Missing on new project (no `CLAUDE.md`): halt — "Run `sdd-superpowers:sdd-init` first."
- Missing on existing project: offer one-time creation dialogue (same 4 questions as `sdd-superpowers:sdd-init` Step 5.4), write `docs/git-convention.md`, then continue.

```bash
# Confirm baseline tests pass
<project test command>
```
If tests fail: stop, report failures, do not proceed.

## Step 2: Derive Tasks, Waves, and the Progress Log

### 2a. Read source files

Read `docs/specs/<NNN>-<slug>/plan.md` and `spec.md` in full.
- Missing plan, but `spec.md` is an approved bounded mini-spec (Problem / Acceptance Criteria / Contracts / Out of Scope, `Status: Approved`): run Native mode (Step 4) with each acceptance criterion as one task. Progress log first line: `# SDD progress — spec: docs/specs/NNN-slug/` (see 2c).
- Missing plan and no approved mini-spec: "No plan.md or approved mini-spec found at docs/specs/NNN-feature/. Run sdd-specify or sdd-plan first." Halt.
- Plan with no tasks: "plan.md has no sections to derive work units from." Halt.

### 2b. Tasks and waves

Each `### Task <N>` block is one work unit. Wave 0 is task T0 (`### Task T0`): it runs first, sequentially, in place, before any later wave. Group units by their `**Wave:**` field. Record them in TodoWrite. Restart detection: run `git log --oneline`; a task whose heading appears in a commit message is complete — skip it.

### 2c. Progress log

### Progress lines

Create `docs/specs/NNN-slug/progress.md` (committed) if absent, on the plan path and the bounded path alike. First line, always: `# SDD progress — spec: docs/specs/NNN-slug/`. Append, never rewrite. Only the controller writes this file; implementer agents never do. Line templates:

- `Phase: execute — started — <date>`: write it on entry. Append no second started line only when the LAST `Phase:` line is already `Phase: execute — started — <date>` (resumed run). Otherwise, including re-entry after a later phase or after a MAJOR spec update re-ran specify/plan, append it.
- `Phase: execute — complete — <date>`: written in Step 5, only after verification passes; never earlier.
- `Wave <n>: <check|complete> — <detail>`: check detail is `files disjoint: yes/no; deps earlier-wave: yes/no`.
- `Task <task-id>: complete — commits <sha>..<sha> — tests: <result>`: result copied from a test run in this session.
- `Ruling: <decision> — <why> — <cost if wrong>`: written before the ruled action takes effect.
- `BLOCKED: <task-id> — <cause> — <action taken>`: write it whenever an implementer reports BLOCKED or NEEDS_CONTEXT, and on any stop condition.
- `Finding: <summary> — <deferred|noted>`: for an out-of-scope issue seen during execution.

A ruling covers any ambiguity, conflict, or plan defect that is not one of the four stop conditions.

## Step 3: Parallel Mode — Waves

For each wave, in order:

1. **Wave check.** Verify (a) the file sets of its tasks are pairwise disjoint, and (b) each task consumes only interfaces committed in an earlier wave. Write the `Wave <k>: check` line.
2. **Failing check:** run the conflicting tasks sequentially in place and write a `Ruling:` line saying why.
3. **Single-task wave:** run the task in place on the feature branch. No worktree.
4. **Passing check, 2+ tasks:** dispatch every task of the wave in ONE message, one `implementer` agent (`agents/implementer.md`) per task, each with `isolation: "worktree"`.

When disjointness or earlier wave interfaces cannot be confirmed, default to sequential. Do not invent concurrency.

### Dispatch contents

Every dispatch names the `implementer` agent and carries:
- the plan path and the exact heading of the task section (the agent reads only that section), and the spec path;
- the feature branch name and the **base SHA** (`git rev-parse HEAD`, recorded before dispatch).

The harness creates `isolation: "worktree"` worktrees from the default branch, not the feature HEAD. So the implementer's step 1 is `git reset --hard <base-sha>` on its own empty task branch. If that is refused, it reports BLOCKED; the controller re-dispatches with context or runs the task in place with a `Ruling:`.

The implementer follows `sdd-superpowers:test-driven-development` (prose and config use grep RED then GREEN), runs the full suite, commits with the task heading in the message, and reports DONE, DONE_WITH_CONCERNS, NEEDS_CONTEXT, or BLOCKED.

### Worktree creation denied

If the sandbox or permissions deny worktree creation, run that wave sequentially in place and write a `Ruling:` line.

### Integration

After all agents of a wave report DONE, integrate in plan task order:

1. Single-commit task: cherry-pick its commit onto the feature branch. This yields the same linear history as rebase plus `--ff-only`.
2. Multi-commit task: rebase the task's commit range onto the feature branch, then `git merge --ff-only <task-branch>`.
3. Delete the task branch afterwards.
4. Run the full suite. **Green-between-integrations:** the integrated task's own tests pass and no previously passing test now fails. Wave 0 tests of not-yet-integrated tasks may still be red.
5. Record the `Task <N>: complete` line.

History stays linear: no merge commits from task integration, and each task's commits stay individual.

**Wave end:** run the full suite. Every test owned by the wave must pass, otherwise the wave is not complete. Then write `Wave <k>: complete`.

### Handling status

| Status | Action |
|--------|--------|
| DONE | Integrate (above) |
| DONE_WITH_CONCERNS | Correctness concern: fix or re-dispatch first. Observational: integrate and note it |
| NEEDS_CONTEXT | Add the missing context and re-dispatch |
| BLOCKED | Add context, re-dispatch on a new HEAD, split the task, or escalate to the user |

Never retry unchanged. A rebase conflict or non-green integration: rebase-retry or re-dispatch the task on the new HEAD. On the **second** failure of the same task, re-dispatch the same `implementer` with a dispatch-time `model: opus` override (the most capable model).

## Step 4: Native Mode

The session implements each task itself, in plan order, under `sdd-superpowers:test-driven-development`. No implementer agents, no worktrees. Commit each task with its heading in the message (`sdd-superpowers:using-git`), then write the same `Task <N>: complete` progress line. Same progress log, same rulings, same single final review.

## Step 5: Final Verification and Review

1. Run the full suite and read the complete output. Failures: `sdd-superpowers:systematic-debugging` first.
2. Invoke `sdd-superpowers:verification-before-completion` (hard gate).
3. Only after verification passes, write `Phase: execute — complete — <date>`.
4. Invoke `sdd-superpowers:sdd-review` once. It is the only review: no per-task, per-wave, or follow-up review rounds.
5. Use `sdd-superpowers:finishing-a-development-branch`. Do not merge, push, or delete branches directly.
6. Final message: list every progress-log `Ruling:` line, in log order, none omitted, under the heading "Rulings I made".

## When a Task Fails Repeatedly

If a task is still BLOCKED after context and the `model: opus` override:
1. Plan problem: fix via `sdd-superpowers:sdd-spec-update` and continue.
2. Spec ambiguity: rule on it using the spec as the authority.
3. Architectural issue (3+ different fixes fail): stop, invoke `sdd-superpowers:systematic-debugging`, and discuss with the user.

## Mid-Flight Spec Changes

1. STOP the current task.
2. Invoke `sdd-superpowers:sdd-spec-update` to classify PATCH / MINOR / MAJOR and version the spec.
3. Propagate to `plan.md` as directed, then resume from the updated `plan.md` task blocks (completed ones stay recorded in the progress log). MAJOR: re-derive all waves.

## Integration

- Agent: `implementer` (`agents/implementer.md`), which uses `sdd-superpowers:test-driven-development`.
- `sdd-superpowers:subagent-driven-development` covers the sequential in-session dispatch variant.
- On failure: `sdd-superpowers:systematic-debugging`.
- On completion: `sdd-superpowers:sdd-review`, then `sdd-superpowers:finishing-a-development-branch`.
