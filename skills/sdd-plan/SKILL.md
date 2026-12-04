---
name: sdd-plan
description: Use when a feature spec exists and needs to become a technical implementation plan
model: opus
effort: high
---

# SDD: Plan

**Announce at start:** "I'm using the sdd-plan skill to create the implementation plan."

## Overview

Turn an approved spec into a contract-level plan: interfaces and test cases, no implementation code.

<examples>
<example>
<context>spec.md exists but its status is still "Draft" and three [NEEDS CLARIFICATION] items remain open.</context>
<correct>Do NOT plan. Redirect to sdd-specify to resolve the clarifications and get approval.</correct>
<incorrect>Plan against the Draft spec — open items surface mid-plan as unknowns.</incorrect>
</example>
</examples>

<HARD-GATE>
Do NOT start planning until `spec.md` exists, the user explicitly approved it in this session, zero `[NEEDS CLARIFICATION]` items remain, and its status is `Approved`.
</HARD-GATE>

## Quick Reference

Output: `docs/specs/NNN-slug/plan.md` only. Data-model and API contracts live in the spec's Design and Contracts section.

Call `EnterPlanMode` before drafting and `ExitPlanMode` for approval before writing `plan.md`.

Plan structure: `**Spec:**`/`**Decisions:**` header, Global Constraints, Review Focus (at most 5 entries), Wave 0: Contracts and Stubs, task waves, integration verification. Each task has `**Files:**`, `**Interfaces:**` (Consumes/Produces, exact signatures), `**Test cases:**` (name, Given/When/Then, expected), `**Implements:**`, `**Depends on:**`, `**Wave:**`.

Only Wave 0 holds code: real interface stubs and failing contract tests.

**Wave rule:** tasks share a wave only if their file sets are disjoint and they consume only interfaces committed in an earlier wave.

**REQUIRED READING:** [reference.md](reference.md)

## No Placeholders

These are plan failures:
- Missing signatures in `**Interfaces:**`
- Missing test cases for a task
- "Handle edge cases" or "add error handling" without named cases
- References to interfaces not defined in Wave 0 or an earlier task
- "TBD", "TODO", "implement later"

Missing implementation code is NOT a failure; implementation or test code outside Wave 0 is forbidden.

## Self-Review

1. **Spec coverage** — every FR has a task; list gaps
2. **Placeholder scan** — search for the failures above
3. **Interface consistency** — Consumes and Produces signatures match across tasks
4. **Review Focus** — at most 5 entries, each pinned by a named test case in the owning task

## Execution Handoff

After saving `plan.md`, offer two modes and recommend one with a one-sentence reason from the plan:

- **Parallel** — implementer subagents per task, one worktree per task in multi-task waves.
- **Native** — this session implements the plan itself, then one final review.

Then run `sdd-superpowers:sdd-execute`.

## Constraints

- Does NOT make decisions untraceable to a spec requirement
- Does NOT plan while any HARD-GATE condition is unmet

## Error Handling

- **`EnterPlanMode`/`ExitPlanMode` are unavailable in the current environment**: Present the draft as a normal message and get explicit approval before writing `plan.md`.
- **No ADR exists for a feature with unresolved tech choices**: Offer `sdd-superpowers:sdd-brainstorm` to produce the ADR first.
- **User requests gate bypass**: The gate is "no plan without an approved spec." A plan on a Draft spec needs rework when the spec changes; offer to resolve open items first.
