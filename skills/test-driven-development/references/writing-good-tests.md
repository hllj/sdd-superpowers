# Writing Good Tests

Read when writing or changing tests, adding mocks, or adding test helpers. Two rules: every test names the break it catches, and every test exercises the real thing.

## Name the break

Before the test body, name the production change that should make it fail, and whether that change is a bug or a decision. Cannot name one: redesign around an observable behavior.

- **Derive expectations independently.** Use literals and hand-checked fixtures; table-driven tests with literal `want` values are the preferred shape. An expectation computed by the code under test passes whatever that code does.

  ```typescript
  // Mirror assertion: the same builder computes both sides, always true
  expect(buildSearchQuery({ tag: 'urgent' })).toBe(buildSearchQuery({ tag: 'urgent' }));
  // Hand-derived literal
  expect(buildSearchQuery({ tag: 'urgent' })).toBe('tag:"urgent"');
  ```

- **No change detectors.** If only intentional decisions can fail a test (a constant's value, exact message wording, private structure), it fires on redesign and sleeps through bugs. Test the behavior that depends on the decision: not `MAX_RETRIES === 5`, but "a failing call is retried 5 times and never a 6th."
- **Behavior, not text.** Asserting that a script or config contains an exact line proves only that the source is the source. Run scripts on controlled inputs and assert outputs, side effects or exit codes. Prose for humans earns no test.
- **Your code, not the framework.** Test the contract at your boundaries: the route you register, the query you emit, the payload you produce. When upstream behavior surprised you, write one narrow characterization test naming the assumption. Constructors, getters, constants and trivial forwarding earn tests only when they validate, normalize, default, derive, enforce or cause side effects.

## Exercise the real thing

- **A mock earns no assertions.** An assertion that passes when the mock is present and fails when it is absent says nothing about the component. Assert real behavior, or unmock it, or delete the assertion.
- **Mock at the right level.** Learn the real method's side effects first; mock the slow or external operation and keep what the test depends on real. Unsure: run against the real implementation and observe.

  ```typescript
  // Wrong: the mock swallows the config write that duplicate detection reads
  vi.mock('ToolCatalog', () => ({ discoverAndCacheTools: vi.fn().mockResolvedValue(undefined) }));
  // Right: mock only the slow server startup; the config write stays real
  vi.mock('MCPServerManager');
  ```

- **Make doubles specific.** When arguments, call counts or order are part of the contract, assert them. Give each branch (success, error, malformed) its own fixture, so the wrong branch cannot satisfy the expectation.
- **Mirror real data completely.** Mock the whole structure, not just the fields the test reads; partial mocks pass while integration breaks.
- **Production classes carry production methods only.** Cleanup only tests call (a `destroy()`) belongs in test utilities.
- **Prefer real components over complex mocks.** When mock setup outgrows the test logic, switch to an integration test.

## Tests ship with the implementation

Write the tests the behavior needs and only those: trivial code and human prose earn none, and a test written to satisfy process costs maintenance forever.

## Mutation check

Before finishing a test file, mentally mutate the production code. At least one test should fail for each realistic mutation:

- wrong constant or argument
- wrong branch handler
- missing state change or side effect
- empty or default return
- missing validation for zero, empty, nil, unauthorized or malformed input

A mutation nothing catches means unprotected behavior or a tautological test.

## Warning signs

- Setup and assertion share one object, guaranteeing equality
- The test can fail only by a crash or a missing selector
- It fails on every intentional change, never on accidental breakage
- Expected values hide behind loops, builders or helpers
- It greps source text
- It would still matter if only the framework remained
- It exists for coverage and checks no outcome
- An assertion targets a `*-mock` test ID
- A method is called only from test files
- Mock setup is over half the test, or you cannot say why the mock is needed
