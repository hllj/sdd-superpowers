# Implementation Plan: Fixture Feature

**Goal:** A fixture plan for the sdd brief and lint tests.
**Spec:** docs/specs/032-feat/spec.md
**Created:** 2026-12-04

## Context

CONTEXT-ONLY-MARKER lives outside the brief.

## Global Constraints

- GC-MARKER-ONE: quote every variable.
- GC-MARKER-TWO: exit codes are 0, 1 or 2.

## Review Focus

1. First risk.
2. Second risk.

## Wave 0: Contracts and Stubs

```bash
stub() { return 1; }
```

## Wave 1: Build

### Task T1: Task number 1

**Implements:** FR-1 | **Satisfies:** AC-1.1

**Files:**
- Create: `src/t1.sh`

**Interfaces:**
- Produces: `t1_run <arg>` prints the result and exits 0.

**Test cases:**
- "T1-ONLY-MARKER runs"

**Depends on:** Wave 0
**Wave:** 1

### Task T2: Task number 2

**Implements:** FR-2 | **Satisfies:** AC-2.1

**Files:**
- Create: `src/t2.sh`

**Interfaces:**
- Produces: `t2_run <arg>` prints the result and exits 0.

**Test cases:**
- "T2-ONLY-MARKER runs"

**Depends on:** Wave 0
**Wave:** 1

### Task T3: Task number 3

**Implements:** FR-3 | **Satisfies:** AC-3.1

**Files:**
- Create: `src/t3.sh`

**Interfaces:**
- Produces: `t3_run <arg>` prints the result and exits 0.

**Test cases:**
- "T3-ONLY-MARKER runs"

**Depends on:** Wave 0
**Wave:** 1

## Wave 2: Integration

WAVE2-ONLY-MARKER follows the last task.
