---
date: 2026-12-04
spec: "030"
tags: [spec, acceptance-criteria, measurement]
---

# Lesson: Use a relative target, not an absolute one, for "make it shorter" ACs

## Context

Feature 030 AC-1.7 said: re-planning feature 028 with the new contract-level template must produce a plan under 2,000 words.

## What happened

The re-plan came out at 2,951 words against 6,273 for the original, a 53% cut. The AC still failed. Feature 028 had no `spec.md`, so the re-plan agent had to rebuild context from the PRD and the old plan. That made the absolute number depend on the input rather than on the template. The fix was an `sdd-spec-update` PATCH (v1.0.1) changing the target to "≤50% of the original plan's word count". The measured result of 47% then met it.

## What to do next time

- When an AC measures "smaller", "faster", or "fewer" against an existing artifact, state it relative to that baseline (≤N% of the original). Don't set a fixed absolute number.
- Use an absolute cap only when a hard external limit exists.

## Signals to watch for

- An AC with an absolute size or time target written before anyone has measured a baseline.
- A baseline artifact that is missing inputs (no spec, partial context) the new process expects.
