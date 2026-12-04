---
name: sdd-specify
description: Use when a user describes a new feature, idea, or problem without an existing spec — before any planning, research, or code
model: opus
---

# SDD: Specify

## Overview

Turn ideas (or an approved PRD from `sdd-superpowers:sdd-brainstorm`) into a precise, executable specification — the source of truth for all downstream planning and code.

<examples>
<example>
<context>User says "we need to add rate limiting to the API."</context>
<correct>Invoke sdd-specify. Create spec.md (problem, goals, stories, acceptance criteria) before any planning or code.</correct>
<incorrect>Jump to planning ("token bucket") — specs describe WHAT, before HOW.</incorrect>
</example>
<example>
<context>User says "the idea is clear enough, let's just start the plan."</context>
<correct>A clear idea still needs a written spec — it is what plan and code are validated against.</correct>
<incorrect>Proceed to sdd-plan without a spec — no source of truth.</incorrect>
</example>
</examples>

<HARD-GATE>
Do NOT write any implementation code, scaffold any project, or make any architectural decisions until a spec is approved and written. This skill produces ONLY the specification.
</HARD-GATE>

## When to Use

- A new feature, idea, or problem needs formalizing
- `prd.md` exists from `sdd-superpowers:sdd-brainstorm` (fast-path)
- NOT when spec already exists — go to `sdd-superpowers:sdd-plan`
- NOT when the idea is still fuzzy — run `sdd-superpowers:sdd-brainstorm` first

## Intent First

Dispatch an `Explore` agent before the first question; if purpose is unknown, ask about intent first; write back what the user said vs. what you assumed. Approval applies only to the artifact presented. Details: Intent Discovery in [reference.md](reference.md).

## Quick Reference

Spec output: `docs/specs/NNN-<slug>/spec.md`

Sections (in order): see `template.md`; Problem Statement through Out of Scope.

Bounded changes use a one-page mini-spec; architectural specs get the `spec-challenger` pass.

**Fast-path:** with `prd.md`, Steps 2–3 are skipped.

**REQUIRED READING before proceeding:** [reference.md](reference.md) — Steps 1–8, spec.md template, self-review checklist, anti-patterns, handoff.

## Remember

- WHAT, never HOW — no technology mentions
- Every acceptance criterion is testable
- `[NEEDS CLARIFICATION]` over vague text

## Self-Review

After writing the spec, check testability, no placeholders, Goals vs Non-Goals placement, and captured Open Questions (full checklist and `spec-challenger` pass for architectural specs in reference.md). Fix issues before presenting the spec.

## Execution Handoff

After explicit user approval, set `Status: Draft` → `Status: Approved` in `spec.md`, then hand off: architectural → `sdd-superpowers:sdd-plan`; bounded mini-spec → `sdd-superpowers:sdd-execute` (Native).

## Constraints

- Does NOT write code, scaffold, or make architectural decisions — produces only spec.md
- Does NOT proceed to sdd-plan or any downstream skill before the spec is explicitly approved
- Does NOT leave [NEEDS CLARIFICATION] items unresolved in the final approved spec

## Error Handling

- **Spec already exists for this feature**: Redirect to `sdd-superpowers:sdd-plan` if no plan exists, or to `sdd-superpowers:sdd-spec-update` if a change is needed.
- **Idea is still fuzzy with competing approaches**: Redirect to `sdd-superpowers:sdd-brainstorm` before proceeding — a fuzzy idea produces a fuzzy spec.
- **User requests gate bypass**: Explain that without a spec there is no source of truth; offer to write it now.
