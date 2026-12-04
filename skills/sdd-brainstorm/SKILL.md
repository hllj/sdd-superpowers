---
name: sdd-brainstorm
description: Use when an idea is fuzzy, exploratory, has competing approaches, or needs a technology/architecture decision investigated before specification
model: opus
effort: high
---

# SDD: Brainstorm

Turn a fuzzy idea into an approved PRD and ADRs for `sdd-superpowers:sdd-specify`.

## Steps

1. Run `sdd steering sdd-brainstorm`.
2. Dispatch an `Explore` agent over the codebase, `docs/specs/` and `docs/adr/` before the first question.
3. Ask one question at a time, intent first; write back what the user said versus what you assumed. Split a multi-subsystem idea first.
4. Propose 2-3 approaches with a recommendation. UI or layout questions use `references/visual-mockups.md`.
5. Investigate each ADR-worthy decision; the rest stay inline in the PRD (`references/process.md`).
6. Present the design in sections, asking in chat after each.
7. Run `sdd new <slug>`, then append the started line (`references/process.md`). Report the number and branch plainly.
8. Write ADRs from `templates/adr.md` (Proposed), then `prd.md` from `templates/prd.md`.
9. Run the review loop in `references/prd-reviewer.md`.
10. Ask one chat question with options (approve, change PRD, change ADR). On approval set each ADR to Accepted, append the complete line, invoke `sdd-superpowers:sdd-specify`.

## Gates

- No specify, plan or code until the user approved `prd.md` and every linked ADR.
- An ADR goes Proposed to Accepted only on that approval; a superseded ADR is marked "Superseded by <id>", never deleted.
- The PRD review loop runs at most 3 times, then goes to the user.
- Approval covers only the artifact shown.

## References

- `references/process.md`: choosing and investigating ADR decisions, progress lines.
- `references/visual-mockups.md`: when a question is about UI or layout.
- `references/prd-reviewer.md`: at step 9.
