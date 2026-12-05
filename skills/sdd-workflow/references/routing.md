# Routing

## Classification

| Path | Meaning | Flow |
|------|---------|------|
| spike | A question to answer | Answer or recommendation only; no committed changes. Code worth keeping upgrades the path |
| bounded | Small, clear, contained | Mini-spec, then Native execution, review, evidence, merge gate. No `plan.md`; `sdd-superpowers:sdd-specify` owns the challenger |
| architectural | Cross-cutting or hard to reverse | Brainstorm or specify, plan, execute, review, merge gate |

## Routing table

| Situation | Invoke |
|-----------|--------|
| Fuzzy idea, competing directions, or a technology decision to investigate | `sdd-superpowers:sdd-brainstorm` |
| Clear idea: a concrete user action and outcome | `sdd-superpowers:sdd-specify` |
| Spec approved | `sdd-superpowers:sdd-plan` |
| Plan saved | `sdd-superpowers:sdd-execute` |
| Implementation complete, or "review this" | `sdd-superpowers:sdd-review` |
| Error or unexpected behaviour | `sdd-superpowers:systematic-debugging` |
| About to claim done | `sdd-superpowers:verification-before-completion` |
| Merge decision | `sdd-superpowers:finishing-a-development-branch` |
| Change to an approved spec | `sdd-superpowers:sdd-specify` |
| Connect a custom skill | `sdd-superpowers:sdd-integrations` |
| Ending a session | `sdd-superpowers:session-wrap` |

## Brainstorm or specify

Pick brainstorm for "explore", "not sure", "what if", "something like", no stated outcome, or several directions in one message. Otherwise pick specify. Decide silently and say which you chose.

An idea spanning two or more independent subsystems is decomposed first: ask one chat question listing the pieces, and start with the one the user picks.
