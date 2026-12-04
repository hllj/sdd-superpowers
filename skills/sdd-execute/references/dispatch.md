# Dispatch

## Dispatching one task

1. Run `sdd brief <plan> <task-id>`. It prints an absolute `brief:` path and a `report:` path relative to the implementer's working root, and clears any stale report from an earlier attempt.
2. Dispatch the `implementer` agent (never inherit a model) with this shape, filled in:

```text
<one line: where this task fits>
Read first: <brief path>   (your requirements; use its values verbatim)
Prior decisions: <only interfaces/rulings this task consumes, or "none">
Worktree: <path>   Base SHA: <sha>
Write your full report to: <report path>   (relative to your working root; never commit it)
Reply in ≤15 lines: Status, commits, one-line test result, concerns, report path.
```

3. Base SHA is `git rev-parse HEAD`, recorded before dispatch.
4. Never paste prior history, earlier reports or transcripts into the dispatch. Prior decisions name only what this task consumes.
5. Read the reply for the status. Read the report only when you need detail: from `<worktree>/<report path>`, or from the main checkout for an in-place run.

## Handling status

| Status | Action |
|---|---|
| DONE | Integrate (see parallel.md) |
| DONE_WITH_CONCERNS | Correctness concern: fix or re-dispatch first. Observational: integrate and note it as a `Finding:` |
| NEEDS_CONTEXT | Add the missing context to the brief or Prior decisions and re-dispatch |
| BLOCKED | Add context, re-dispatch on the new HEAD, split the task, or rule on it |

On every BLOCKED or NEEDS_CONTEXT, append a `BLOCKED:` line.

## Escalation

1. Never retry unchanged. A rebase conflict or a non-green integration means re-dispatch on the new HEAD.
2. After the second failure of the same task, re-dispatch the same `implementer` with a dispatch-time `model: opus` override.
3. Still blocked after opus:
   - plan defect: fix `plan.md`, record a `Ruling:`, continue;
   - spec ambiguity: rule on it, with the spec as the authority;
   - spec change needed: stop the task and take it through `sdd-superpowers:sdd-specify`, which classifies it; only MAJOR stops for the user;
   - repeated fixes failed: run `sdd-superpowers:systematic-debugging`, which owns when to stop.

## Progress

`Task` and `BLOCKED:` line templates are in Progress lines of [parallel.md](parallel.md). The controller writes them; implementers never touch `progress.md`.
