# ADR-030-contract-level-plans: Contract-Level Plans Without Implementation Code

**Status:** Accepted
**Date:** 2026-12-04
**Feature:** 030-lean-parallel-evidence-pipeline

## Context

`sdd-plan` currently requires a code block for every code step ("No Placeholders"), inherited from `obra/superpowers` `writing-plans`. Recent plans run 6,000–7,500 words (027: 7,483; 028: 6,273), are slow to write and review, and drift from the code that actually ships. Superpowers 6.4.1 still puts full code in plans on purpose — so implementers can run on the cheapest model tier as transcription.

Requirements from the PRD that bear on this decision:

- Plans must be cheap to write and quick for a human to approve.
- Implementers run on Sonnet (mid-tier) and in parallel, so interfaces between tasks must be unambiguous.
- Contracts and design already live in `spec.md`; the plan must not duplicate them.

## Options Considered

### Option A: Full code in plan (status quo, superpowers style)

**Pros:** Implementer is transcription — cheapest model works; type consistency checked at plan time.
**Cons:** Longest plans; plan rewrite on any design change; duplicates design reasoning that belongs in the spec; Opus spends tokens writing code twice.

### Option B: Interfaces + test cases, Wave 0 real (chosen)

Each task carries Files, Interfaces (Consumes/Produces with exact signatures), test cases (name + Given/When/Then + expected), `Implements`, `Depends on`, `Wave`. No implementation or test code — except Wave 0, which commits real interface stubs and failing contract tests.

**Pros:** Plans shrink to interface level; parallel tasks share an executable contract (Wave 0) instead of prose; Sonnet is sufficient for prose-to-code with a named test list.
**Cons:** Implementers exercise judgment, so output varies more; type mistakes surface at execution, not plan time — mitigated by Wave 0 stubs that fail compilation/tests on mismatch.

### Option C: Goal + AC only

**Pros:** Thinnest plan.
**Cons:** Implementers invent interfaces independently — guaranteed semantic conflicts under parallel execution.

## Decision

**We chose Option B** because the PRD requires both a short plan and safe parallel execution: Option A fails the first, Option C fails the second. Wave 0 turns the interface block into code that every later wave can trust.

## Consequences

- "No Placeholders" is rewritten: missing signatures, missing test cases, or "handle edge cases" without named cases remain plan failures; missing implementation code is not.
- The implementer model floor is mid-tier (Sonnet), never Haiku.
- If superseded (back to full code), Wave 0 remains useful and the implementer could drop to the cheapest tier.
