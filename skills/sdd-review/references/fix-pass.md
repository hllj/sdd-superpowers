# Fix Pass

Evaluate each finding technically before acting. No performative agreement, no thanks, no "you're right".

1. Verify: check the finding against the current code and the spec. A finding on code that does not match is dropped with a note.
2. Spec over YAGNI: a finding that adds behaviour the spec does not ask for is a Ruling, not a fix. A finding the spec requires is fixed even if it looks unnecessary.
3. Clarify first: if any finding is unclear, ask about all unclear items before implementing any.
4. Fix Critical and Important findings one at a time, in one pass. Each fix gets a test that fails first, then passes: record RED then GREEN.
5. Run the full suite; it must be green after the pass.
6. A Critical or Important finding you decline to fix gets a 3-field Ruling: decision, why, cost if wrong.
7. Minor findings are never fixed here. Record each as `Finding: <summary> — deferred` and list it under Deferred Minors.
8. Push back with technical reasons when a suggestion breaks behaviour, lacks context, or conflicts with an approved decision. The pass ends here: no re-review.
