---
name: sdd-specify
description: Use when a user describes a new feature, idea, or problem without an existing spec, or a change to an approved spec — before any planning, research, or code
model: opus
---

# SDD: Specify

Write the spec that planning and code are checked against, and keep it current.

## Steps

1. Run `sdd steering sdd-specify` and apply it.
2. Take the type (bounded or architectural) from `sdd-superpowers:sdd-workflow`. A change to an approved spec goes to `references/change.md`.
3. Run `sdd new <slug>`, unless `sdd-superpowers:sdd-brainstorm` already made the directory; append the started line (`references/create.md`).
4. Dispatch an `Explore` agent, then ask one question at a time, intent first; write back what the user said versus what you assumed. Skip the questions for a valid `prd.md`.
5. Outline the problem, 2-3 stories and the AC scope; ask in chat to confirm.
6. Write `spec.md` from `templates/spec.md`, or a bounded change from `templates/mini-spec.md`, with its `**Type:**` line.
7. Self-review (`references/create.md`); architectural specs also get `references/challenger.md`.
8. Ask one chat question with options. On approval set the status, append the complete line, hand off: architectural to `sdd-superpowers:sdd-plan`, bounded to `sdd-superpowers:sdd-execute` (Native).

## Gates

- No code, scaffolding or architecture decision until the spec is approved.
- Every criterion is `AC-N.M` in Given/When/Then; every spec has a `**Type:** bounded|architectural` line.
- The `spec-challenger` runs only for architectural specs.
- `Status: Approved` only after the user approves in chat.
- Spec changes: PATCH, MINOR or MAJOR with version and Changelog, a spec Ruling, no Phase line; MAJOR stops for the user.

## References

- `references/create.md`: writing a spec, AC rules, checklist, progress lines.
- `references/challenger.md`: architectural specs.
- `references/change.md`: changing an approved spec.
