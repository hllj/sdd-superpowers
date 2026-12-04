# PRD reviewer

Run after `prd.md` and every linked ADR are written, and each time they change. One dispatch reviews all of them together, in one pass.

## Loop

1. Dispatch the reviewer below as an inline general-purpose agent with `model: sonnet`.
2. If it returns Issues Found, fix them and dispatch again.
3. Stop after 3 loops, even with issues left. Give the user the remaining issues in plain language and ask how to proceed, with options.
4. If it returns Approved, go to the approval question in `sdd-superpowers:sdd-brainstorm`.

## Reviewer prompt

```markdown
Agent (general-purpose), model: sonnet
description: Review PRD and ADRs

You review a PRD and its architecture decisions before they are formalized into a spec.
PRD: <prd-path>
ADRs: <adr-paths>

Required PRD sections, non-empty, in order: Problem, Users & Context, Goals, Non-Goals, Success Criteria, Architecture Decisions (linking every ADR), Out of Scope.
Required ADR sections, non-empty, in order: header (Status, Date, Feature), Context, Options Considered (at least two), Decision, Consequences.

Flag only what would make the spec step re-ask a question already answered, or build on a contradiction:
- Completeness: TODO, TBD, empty or missing sections.
- Consistency: contradictions between the PRD and an ADR, or inside one.
- Clarity: statements too ambiguous to specify.
- Scope: more than one independent feature.
- YAGNI: unrequested features.
- ADR quality: a Decision tied to a PRD requirement, genuinely distinct options, and a decision that is hard to reverse or contested rather than trivial.

Skip wording and style. Approve unless there are serious gaps.

Reply with:
Status: Approved | Issues Found
Issues: - [file][section]: the issue, and why the spec step would trip on it
Advice (does not block): - ...
```
