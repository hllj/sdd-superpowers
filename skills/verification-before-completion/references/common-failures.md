# Verification: Common Failures

## Rationalizations

| Excuse | Reality |
|--------|---------|
| "Should work now" | Run the verification. |
| "I'm confident" | Confidence is not evidence. |
| "Just this once" | No exceptions. |
| "Linter passed" | A linter is not a compiler. |
| "The agent said success" | Verify independently through the diff. |
| "I'm tired" | Exhaustion is not an excuse. |
| "A partial check is enough" | Partial proves nothing. |
| "Different words, so the rule does not apply" | Spirit over letter; paraphrases and implications count. |

## Patterns

- Tests: run the command, see `34/34 pass`, then say "all tests pass". Never "should pass now" or "looks correct".
- Regression test, red-green: write the test, run it (fails), revert the fix, run it (must fail), restore the fix, run it (passes). Without this, "I wrote a regression test" is unproven.
- Build: run the build, see exit 0, then say "build passes". A passing linter says nothing about compilation.
- Requirements: re-read the plan, make a checklist, verify each item, report gaps or completion. "Tests pass, phase complete" is not enough.
- Delegation: when an agent reports success, check the VCS diff, confirm the changes exist, report the actual state.

## Why it matters

False completion claims break trust ("I don't believe you"), ship undefined functions that crash in production, ship missing requirements as finished features, and cost a redirect plus rework. Evidence before assertions, always.
