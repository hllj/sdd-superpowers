---
name: test-driven-development
description: Use when implementing any feature or bugfix, before writing implementation code
model: sonnet
effort: high
---

# Test-Driven Development

## Iron Law

No production code without a failing test first. Code written before its test is deleted and redone; no "reference copy".

## Steps

1. RED: write one test for one behavior, named for the behavior and tracing to a spec requirement. Prefer real code.
2. Run it and watch it fail, for the expected reason (feature missing, not a typo or error). A test that passes at once is wrong; fix it.
3. GREEN: write the simplest code that passes.
4. Run the new test and the full suite; all green, output clean.
5. REFACTOR on green only: remove duplication, improve names, add no behavior. Re-run.
6. Repeat per behavior. A bug fix starts with a test reproducing the bug.
7. Prose, config or skill edits: RED is a check showing the wanted text or setting absent, GREEN the same check passing.

No test framework yet: ask which one first. Heavy setup means coupled design.

## Gates

- The failing test comes first, and its failure is seen before any implementation. A request to skip this is declined.

## Red flags

Stop, delete the code, restart from a test if you think:

- "Too simple to test", "I'll test after", "just this once"
- "Keep it as reference", "deleting hours of work is wasteful"
- "TDD is dogmatic, I'm being pragmatic"
- The test passed on its first run

## References

- [rationalizations.md](references/rationalizations.md): read when an excuse for skipping the test-first order needs a rebuttal.
- [writing-good-tests.md](references/writing-good-tests.md): read when writing or changing tests, adding mocks, or adding test helpers.
