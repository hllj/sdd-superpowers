---
date: 2026-12-04
spec: "031"
tags: [tests, skill-prose, review, contract-tests]
---

# Lesson: Token-grep tests for skill prose can pass while the behaviour is missing

## Context

Feature 031's skill-behaviour ACs were tested by grepping skill files for tokens, for example `Resuming spec`, `git diff HEAD -- `, `skip classif`.

## What happened

Every grep test passed, but the final review found two Important gaps:

- **I1:** the resume procedure lived only in `routing.md`. `sdd-workflow/SKILL.md` still said "classify first", so an agent would never reach resume.
- **I4:** session-wrap mentioned the progress-line tokens only for the handoff draft. Its Memory and Lesson phases never used them as sources, which AC-6.5 required.

The tokens existed in the file, just not in the section that has to instruct the behaviour.

## What to do next time

- Scope prose contract tests to the section where the instruction must live, using an awk section extractor. Don't grep the whole file.
- Add an assertion that the entry point (`SKILL.md`) routes to the detailed procedure before any conflicting step.

## Signals to watch for

- An AC phrased "instructions direct Claude to …" tested by a single file-wide grep.
- A behaviour described only in a `reference.md` or `routing.md` that `SKILL.md` doesn't mention at the decision point.
