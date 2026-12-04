# SDD Plan Process

## Pre-implementation checks

Note any failure as a Complexity note under the task where it occurs, with the reason it is justified.

- Simplicity: at most 3 major components, nothing the spec does not require, no unneeded dependency.
- Anti-abstraction: framework features used directly, one canonical model with no parallel DTO chains.
- Integration-first: contracts defined before implementation, contract tests written first (Wave 0).

Data-model and API contracts live in the spec's Design and Contracts section. Reference them; never copy them into the plan.

## Plan quality

- Each task carries `**Implements:** FR-1 | **Satisfies:** AC-1.1`, using the spec's IDs.
- Test cases are a name plus Given/When/Then and an expected result, never "write tests for the above".
- Interfaces list exact function and type names with parameter and return types, because an implementer sees only its own brief.
- Global Constraints holds the spec's project-wide rules and the suite command with its expected output.
- Wave 0 holds real interface stubs and failing contract tests, and is the only place with fenced code.
- These are plan failures: a missing signature, a task with no test cases, "handle edge cases" with no named cases, a reference to an interface no earlier task defines, "TBD" or "TODO".

## Self-review

1. Spec coverage: every FR and AC maps to a task; cover any gap.
2. Traceability: every decision traces to a spec requirement.
3. Placeholder scan: none of the failures above.
4. Interface consistency: Consumes and Produces signatures match across tasks.
5. Review Focus: at most 5 entries, each pinned by a test case in its owning task.

Then save the plan and run `sdd lint plan`. Fix its violations before moving on.

## Choosing the mode

- Parallel: some wave holds 2+ tasks with disjoint files, and worktrees are available.
- Native: tasks are sequential or tiny, or the work is mostly prose and config.

Pick one and give a one-sentence reason from the plan. The user is not asked.

## Summary

Post at most 10 lines: the number of waves and tasks, one line per wave naming its tasks, and the chosen mode with its reason. Link the plan path; do not paste the plan.

### Progress lines

Append each with `sdd progress add <spec-dir> "<line>"`.

- `Phase: plan — started — <date>`: on entry; duplicates follow `sdd-superpowers:sdd-workflow` progress rules.
- `Ruling: Execution mode <Parallel|Native> — <reason from the plan> — <cost if wrong>`: after the lint passes.
- `Phase: plan — complete — <date>`: after the summary is posted.
