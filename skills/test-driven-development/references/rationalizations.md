# TDD Rationalizations

Every row ends the same way: delete the code, write the test, watch it fail.

| Excuse | Reality |
|--------|---------|
| "Too simple to test" | Simple code breaks; the test takes 30 seconds. |
| "I'll test after" | A test that passes at once proves nothing: it may test the wrong thing, test the implementation, or miss cases you forgot. |
| "Tests after serve the same goal" | Tests-after answer "what does this do?"; tests-first answer "what should this do?". After-the-fact tests are biased by what you built. |
| "I tested it manually" | Ad hoc: no record, cannot re-run, easy to forget cases under pressure. |
| "Deleting hours of work is wasteful" | Sunk cost. The waste is keeping code you cannot trust. |
| "Keep it as reference" | You will adapt it, which is testing after. Delete means delete. |
| "Need to explore first" | Fine. Throw the exploration away, then start with the test. |
| "The test is hard to write" | Hard to test means hard to use. Simplify the interface. |
| "TDD slows me down" | It is faster than debugging after the fact. |
| "Manual testing is faster" | It does not prove edge cases, and you re-test on every change. |
| "Existing code has no tests" | You are improving it; add tests for what you touch. |
| "This case is different" | That sentence is the rationalization. |

## Why order matters

Seeing the test fail is the only proof it can catch the bug. Test-first forces edge-case discovery before the implementation exists. Tests-after verify only the cases you remembered, so you gain coverage and lose proof that the tests work.

## Finish checklist

Cannot tick every box means TDD was skipped; start over.

- Every new function or method has a test.
- Each test was watched failing, for the expected reason.
- Minimal code was written to pass each test.
- All tests pass with clean output.
- Tests use real code; mocks only where unavoidable.
- Edge cases and errors are covered.
- Tests verify spec requirements, not only implementation behavior.

## When stuck

| Problem | Solution |
|---------|----------|
| Do not know how to test | Write the wished-for API and the assertion first; ask the user. |
| Test too complicated | The design is too complicated; simplify the interface. |
| Must mock everything | Code too coupled; inject dependencies. |
| Test setup is huge | Extract helpers; still huge, simplify the design. |
