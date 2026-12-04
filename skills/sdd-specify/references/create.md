# Creating a spec

## Fast path

When `docs/specs/NNN-slug/prd.md` exists, check that it has Problem, Users & Context, Goals, Non-Goals, Success Criteria, Architecture Decisions and Out of Scope, all non-empty, and that every linked ADR under `docs/adr/` is Accepted. If so, formalize it straight into `spec.md` and skip the questions. Otherwise tell the user the PRD looks incomplete and ask the questions.

## Questions to cover

- The problem and who has it.
- The users and what they want to do.
- What success looks like.
- Constraints: performance, security, compliance.
- What is out of scope.
- What already exists that this touches.

Offer choices when the space is bounded. Stop once the spec can be written completely.

## Acceptance criteria

Each criterion has Given (state before), When (the action or event) and Then (an observable result a test can assert). IDs are `AC-<story>.<n>`, for example `AC-1.1`.

| Weak | Fix |
|---|---|
| "The system handles errors correctly" | Name the error and the exact response |
| "Then it works" or "the user is happy" | State a concrete UI change, status code or data state |
| Only a Then ("loads in under 2s") | Add the starting state and the trigger |

Mark anything undecided `[NEEDS CLARIFICATION: <question>]`; never guess authentication, retention, pricing or access control. Replace "TBD", "etc.", "as appropriate", "handle gracefully" and "similar to X" with specifics.

## Bounded mini-spec

A bounded change gets `templates/mini-spec.md`: Problem, acceptance criteria, contracts, out of scope. It needs Status Approved before execution, has no challenger pass and no `plan.md`.

## Self-review

Do this yourself, and fix before presenting.

1. Sections are all present and in template order.
2. Every story has criteria and every requirement has Must and Must not.
3. No placeholders or vague phrases remain.
4. No requirement names a technology; move it to Open Questions.
5. Every criterion has all three clauses and an ID, and a test can verify it.
6. The `**Type:**` line is set.

## Approval

Show the spec path and a short summary, then ask one chat question with options. On approval change `**Status:** Draft` to `**Status:** Approved` and keep the version at 1.0.0. No branch work happens here; `sdd-superpowers:sdd-execute` commits the documents.

### Progress lines

Run each as an agent step.

- Entry: `sdd progress add <spec-dir> "Phase: specify — started — <date>"`
- Approval: `sdd progress add <spec-dir> "Phase: specify — complete — <date>"`
