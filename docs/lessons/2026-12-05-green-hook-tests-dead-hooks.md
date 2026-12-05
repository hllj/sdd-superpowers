---
date: 2026-12-05
spec: "033"
tags: [hooks, testing, live-verification]
---

# Lesson: green hook tests can hide a hook that does nothing

## Context

Fixing gate and hook bugs for the 6.0.0 release and for feature 033. The hook test suite was green throughout.

## What happened

Three hooks or lookups were broken while their tests passed:

- The integration check read `skill_name`, but the real Skill tool payload uses `skill`. The hand-made fixture used the wrong key too.
- A `git` mock in the tests read an unexported variable. A modification-time fallback in spec detection hid that the mock never worked.
- The `Stop` hook sent its reminder as `systemMessage`, which is shown to the user and never reaches the model. The tests only checked the output shape. A review missed it and an outside contributor (PR 60) reported it.

## What to do next time

When adding or changing a hook, run it once in real Claude Code (`claude -p ... --plugin-dir <repo> --output-format stream-json --verbose` in a scratch repo) and confirm the effect: the model saw the text, or the tool call was denied. Take fixture payloads from a captured real event, not from memory.

## Signals to watch for

- A fixture or mock written by the same person, at the same time, as the code that reads it.
- A test that asserts the JSON shape of hook output but not what Claude Code does with it.
- A fallback path that returns a plausible answer when the primary lookup fails.
