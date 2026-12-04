# Implementation Plan: <Feature Name>

**Goal:** <One sentence: what this plan delivers.>
**Spec:** docs/specs/<NNN>-<feature-slug>/spec.md
**Decisions:** docs/adr/<NNN>-*.md (if applicable)
**Created:** YYYY-MM-DD

## Global Constraints

<Project-wide rules from spec.md that bind every task — version floors,
naming/copy rules, dependency limits, suite command — one line each, copied
verbatim from the spec.>

## Review Focus

<At most 5 entries. Each names a risky edge case and the test case in the
owning task that pins it.>

1. **<Risk>.** <Why it matters.> Pinned in <task id>: test case "<name>".

## Wave 0: Contracts and Stubs

Wave 0 is the only place fenced code is allowed: real interface stubs and
failing contract tests that every later wave builds against.

### Task T0: Contracts and stubs

**Implements:** <FRs>
**Files:** `path/to/stub.ext`, `path/to/contract-test.ext`
**Interfaces:**
- Consumes: nothing.
- Produces: <exact signatures later tasks rely on>.

**Test cases:**
- `<test name>` — Given <state>, when <action>, then <expected result>.

**Depends on:** nothing
**Wave:** 0

```text
<real interface stubs and failing contract tests go here>
```

Run the suite and confirm the contract tests FAIL. Commit: `test(<NNN>): add contract tests`.

## Wave 1: <Theme>

### Task T1: <Task name>

**Files:**
- Create: `path/to/new-file.ext`
- Modify: `path/to/existing-file.ext`

**Interfaces:**
- Consumes: <exact signature committed in an earlier wave, or "nothing">.
- Produces: <exact signature later tasks rely on>.

**Test cases:**
- `<test name>` — Given <state>, when <action>, then <expected result>.
- `<test name>` — Given <edge state>, when <action>, then <expected result>.

**Implements:** <FRs> | **Satisfies:** <ACs>
**Depends on:** Wave 0
**Wave:** 1

### Task T2: <Task name>

**Files:**
- Create: `path/to/other-file.ext` (disjoint from every other task in this wave)

**Interfaces:**
- Consumes: <interface committed in an earlier wave>.
- Produces: <exact signature>.

**Test cases:**
- `<test name>` — Given <state>, when <action>, then <expected result>.

**Implements:** <FRs> | **Satisfies:** <ACs>
**Depends on:** Wave 0
**Wave:** 1

## Wave N: Integration Verification

**Implements:** All FRs | **Satisfies:** All ACs
**Depends on:** All earlier waves
**Wave:** N

- Run the full suite command from Global Constraints and confirm it passes.
- Check every acceptance criterion from the spec against evidence.
- Commit: `feat(<NNN>): complete <feature name>`.
