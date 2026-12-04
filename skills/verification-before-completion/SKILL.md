---
name: verification-before-completion
description: Use when about to claim work is complete, fixed, or passing
---

# Verification Before Completion

## Iron Law

No completion claim without fresh evidence. Evidence is fresh when it comes from a command run in this session against the current state of the code.

## Steps

1. Before any claim ("done", "fixed", "passing", "works"), a commit, a PR or the next task: identify the command that proves the claim.
2. Run the full command now, not a prior run, a partial run or a subset.
3. Read the whole output: exit code, failure count, warnings.
4. Does the output confirm the claim? If not, state the actual status with the evidence.
5. If yes, make the claim and quote the evidence (counts, exit code).

Claim-to-evidence pairs:

| Claim | Requires |
|-------|----------|
| Tests pass | Test command output with 0 failures |
| Build succeeds | Build command exit 0 (a linter is not a build) |
| Bug fixed | The original symptom's reproduction now passes |
| Agent finished | The VCS diff shows the changes |
| Requirements met | A line-by-line check against the spec |

No test suite: record the manual steps and observed output. CI counts only on the current HEAD; cite the SHA.

## Gates

- Never claim completion without fresh evidence from this session.
- An agent's success report is not evidence; check the diff yourself.

## Red flags

Stop and run the command if you catch:

- "should", "probably", "seems to", "I'm confident"
- "Great!" or "Done!" before running anything
- "Tests passed earlier"
- Committing, pushing or opening a PR unrun
- "Just this once", or being tired and wanting it over

## References

- [common-failures.md](references/common-failures.md): read for rationalization rebuttals and good-versus-bad claim patterns, including regression red-green.
