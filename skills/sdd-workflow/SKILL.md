---
name: sdd-workflow
description: Use when starting any conversation in an SDD project, resuming a feature, or when the user describes a feature, idea, bug or review request
allowed-tools: Bash(sdd status)
---

# SDD Workflow

Current state:

!`sdd status`

## Steps

1. If you were dispatched as a subagent for one task, stop reading this skill.
2. No `CLAUDE.md` and no `docs/specs/`: announce it, invoke `sdd-superpowers:sdd-init`, then return here.
3. Resume before classifying. When `Next:` names a skill, say in one plain sentence the feature, its phase and the next step, then invoke that skill ([resume.md](references/resume.md)).
4. Otherwise state one classification (spike, bounded or architectural) and invite an override ([routing.md](references/routing.md)).
5. Route from the table in routing.md. Choose brainstorm or specify yourself; never ask the user to name a skill or a phase. The routed skill creates the spec.
6. Announce each skill before invoking it. Report every `sdd` result to the user in plain language.
7. When a finished skill's result carries `additionalContext` naming a custom integration, offer it as one chat question with concrete options.

## Gates

- Ambiguous classification takes the heavier path; a path upgrades mid-task with an announcement and never downgrades.
- Integration offers are confirmed with the user one at a time; declining or a failure never blocks the workflow.
- The user's explicit instructions outrank this skill.

## References

- [routing.md](references/routing.md) — read when classifying or choosing the next skill.
- [resume.md](references/resume.md) — read when `Next:` names a skill.
- [progress-rules.md](references/progress-rules.md) — read before appending any progress line.
