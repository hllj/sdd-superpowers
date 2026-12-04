---
name: sdd-brainstorm
description: Use when an idea is fuzzy, exploratory, has competing approaches, or needs a technology/architecture decision investigated before specification
model: opus
effort: high
---

# SDD: Brainstorm

## Overview

Turn fuzzy ideas into a validated PRD and ADRs through dialogue. Both feed `sdd-superpowers:sdd-specify` as a fast-path input.

<examples>
<example>
<context>User says "I'm thinking we might want some kind of notification system — not sure if push, email, or in-app."</context>
<correct>Invoke sdd-brainstorm: competing approaches and an open technology choice — decide before specifying.</correct>
<incorrect>Jump to sdd-specify — the competing approaches become blocking [NEEDS CLARIFICATION] items.</incorrect>
</example>
<example>
<context>User says "I want to add dark mode, it's clear: a CSS variable toggle. Can we just spec it?"</context>
<correct>If the approach is settled and nothing needs investigating, go directly to sdd-specify.</correct>
<incorrect>Brainstorm every idea regardless of fuzziness — wasted overhead.</incorrect>
</example>
</examples>

<HARD-GATE>
Do NOT invoke sdd-specify, sdd-plan, or any implementation skill until the user has approved prd.md and every ADR it links to. Do NOT write code. This skill produces ONLY prd.md and ADR files (plus progress.md bookkeeping).
</HARD-GATE>

## When to Use

- The idea is vague, exploratory, or has competing approaches ("I'm thinking about…", "what if we…")
- A technical decision needs investigation before committing — library/framework choice, performance target, security requirement, external integration
- NOT when the idea is clear, or `prd.md` already exists — go straight to `sdd-superpowers:sdd-specify`

## Quick Reference

Outputs: `docs/specs/NNN-<feature-slug>/prd.md` (WHY/WHAT) and `docs/adr/<NNN>-<slug>.md` per significant technical decision (HOW, and why).

Steps: Explore agent reads codebase first → intent question first, one question at a time → 2-3 approaches with trade-offs → ADRs only for hard-to-reverse or genuinely competing decisions → section-by-section design approval → ADRs (`Status: Proposed`) then `prd.md` → spec review loop (max 3) → user approval, ADRs flip to `Accepted` → invoke `sdd-superpowers:sdd-specify` with the `prd.md` path.

Approval applies only to the artifact presented — an approved idea or design does not approve the spec or plan.

**REQUIRED READING before proceeding:** [reference.md](reference.md) — step table, checklist, flow diagram, templates, investigation guides, review loop, visual companion.

## Constraints

- Does NOT invoke sdd-specify, sdd-plan, or any implementation skill until the user has explicitly approved `prd.md` and every linked ADR
- Does NOT write code — this skill produces only `prd.md` and ADR files (plus `progress.md` bookkeeping)
- Does NOT produce a spec — `prd.md` and ADRs feed into sdd-specify; they are different artifacts
- Does NOT write an ADR for a trivial or obvious decision — mention it inline in `prd.md` instead

## Error Handling

- **`prd.md` already exists**: Skip to `sdd-superpowers:sdd-specify` — do not re-run brainstorm.
- **User wants to jump straight to implementation**: Stop. Redirect through sdd-specify → sdd-plan → sdd-execute first.
- **New technical question after the spec exists (e.g., during sdd-plan)**: Re-invoke narrowly for that one decision — one more ADR, no full re-run.
- **User requests gate bypass**: Explain that unapproved decisions leave no record of why a choice was made; offer to complete the short approval step.
