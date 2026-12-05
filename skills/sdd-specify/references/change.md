# Changing an approved spec

Use when the user adds, drops or corrects a requirement after `Status: Approved`. The spec changes first; plan and tasks follow. A bug in code is not a spec change: use `sdd-superpowers:systematic-debugging`.

## Steps

1. Read the current `spec.md`. Ask one question at a time until the change can be written as a testable criterion: the old behavior, the new one, whether it replaces or extends, and what stays unchanged.
2. Classify it, conservatively (when torn, take the higher bump).
3. Tell the user the bump, the affected artifacts and, for MAJOR, the files at risk. Ask one chat question with options to confirm.
4. Edit `spec.md`, bump `**Version:**`, add a Changelog row and set `**Last Updated:**`.
5. Propagate per the table below.
6. Append the Ruling line below. Append no `Phase:` line.

## Classes

| Bump | Test | Downstream |
|---|---|---|
| PATCH | A developer who built to the old spec changes nothing. Wording, missing detail, a resolved clarification | `spec.md` only |
| MINOR | New code needed, existing code still valid. A new story, FR or criterion | Spec, then affected plan phases; new task blocks marked `[NEW vX.Y.0]`. Finish existing tasks first |
| MAJOR | Built code must be deleted or rewritten. A requirement removed or rewritten, architecture or contract changed | Spec and the full plan; this is a user stop |

A new criterion on an existing story is MINOR, not PATCH. A "wording fix" that contradicts the architecture is MAJOR.

## Edits

- PATCH and MINOR add text; they remove none.
- MAJOR rewrites the affected sections whole and leaves no contradiction.
- Changelog rows read `<version> | <date> | <change and reason>`; no requirement is removed without one.
- Task blocks in `plan.md`: invalidated ones are marked `[INVALIDATED vX.0.0 — <reason>]`, and replacements are new blocks marked `[REWRITE vX.0.0]`. Then re-derive the waves. Existing `Task <N>: complete` progress lines are never rewritten.
- Plan phases changed by a MINOR note `added vX.Y.0`.

## MAJOR stop

List the implemented files that the change invalidates and the tests that cover them, and wait for the user's answer. Touch none of those files before it. After confirmation, re-run `sdd-superpowers:sdd-plan` for the affected phases, then `sdd-superpowers:sdd-execute` to resume. A change that conflicts with a completed task: offer to revert the task, update the spec to match what was built, or add a task to align.

## Resume

PATCH continues where work stopped. MINOR finishes current tasks, then the new ones. MAJOR resumes through the plan.

### Progress lines

Run as an agent step once the user accepts the bump. Fields are separated by ` — `, so never write that inside free text.

- `sdd progress add <spec-dir> "Ruling: spec <PATCH|MINOR|MAJOR> v<X.Y.Z>: <change> — <why> — <cost if wrong>"`
