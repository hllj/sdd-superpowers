# Challenger pass

Architectural specs only. Run it during self-review, after the spec is written and before it is shown.

1. Dispatch the `spec-challenger` agent with the path to `spec.md`. It is read-only and returns edge cases, missing contracts and questions, each tagged with the spec section it would change.
2. Fix edge cases and missing contracts directly in the spec, or mark them `[NEEDS CLARIFICATION: ...]` when only the user can decide.
3. Ask the user its questions one per chat message, with the agent's options and recommended default. Record each answer in the spec before the next question.
4. Stop when no remaining question would change the spec. Then finish the self-review.

Skip this for a bounded mini-spec.
