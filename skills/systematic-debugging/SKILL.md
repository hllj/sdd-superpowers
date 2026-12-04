---
name: systematic-debugging
description: Use when encountering any bug, test failure, or unexpected behavior, before proposing fixes
model: sonnet
effort: high
---

# Systematic Debugging

## Iron Law

No fix without root cause investigation first. Symptom fixes are failures, especially under time pressure.

## Steps

1. Read the error and stack trace in full. Reproduce reliably; if you cannot, gather data instead of guessing.
2. Check recent changes: diff, commits, config, environment.
3. Across component boundaries, log what enters and leaves each and run once to see where it breaks. Trace a bad value backward to its source.
4. Compare with similar working code; list every difference.
5. State one hypothesis ("X is the cause because Y"). Test it with the smallest change, one variable at a time. A miss means a new hypothesis, never a fix on top.
6. Write a failing reproduction through `sdd-superpowers:test-driven-development`, then make one fix at the source. No bundled refactors.
7. Re-run the reproduction and the full suite. Claim success only after `sdd-superpowers:verification-before-completion`.

Three failed fixes: stop and question the architecture with the user before a fourth. Surface a wide blast radius to the user first. No error output given: ask for it.

## Gates

- No fix before root cause is established, even for "just patch line 42".
- After three failed fixes, no more fix attempts until the architecture is discussed.

## Red flags

Return to step 1 if you think:

- "Quick fix now, investigate later"
- "Just try changing X"
- "It's probably X"
- "One more attempt" after two failures
- Each fix reveals a problem elsewhere

## References

- [root-cause-tracing.md](references/root-cause-tracing.md): read to trace a deep-stack bad value to its source; links `find-polluter.sh` for finding which test pollutes.
- [defense-in-depth.md](references/defense-in-depth.md): read after the root cause is found, to make the bug structurally impossible.
- [condition-based-waiting.md](references/condition-based-waiting.md): read for flaky, timing-dependent tests; links `condition-based-waiting-example.ts`.
