---
date: 2026-12-05
spec: "034"
tags: [testing, tdd, hooks]
---

# Lesson: a new test that passes at RED has not reached the code

## Context

Adding a failing test for "no session id: the Stop hook prints nothing" in feature 034.

## What happened

The test passed before any change. It had been appended after the line that removes the shared fixture directory, so the hook saw no SDD project and exited early. An assertion that expects no output passes for any early exit.

## What to do next time

When a new test passes at RED, find out why before writing code. Give a test that expects silence its own fixture, and check that the same setup produces output when the condition under test is absent.

## Signals to watch for

- `assert_empty` or "nothing created" assertions.
- Tests appended at the end of a file, after its cleanup.
