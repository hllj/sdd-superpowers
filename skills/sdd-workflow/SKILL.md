---
name: sdd-workflow
description: Use when starting any conversation in an SDD project
---

<SUBAGENT-STOP>
If you were dispatched as a subagent to execute a specific task, skip this skill.
</SUBAGENT-STOP>

<EXTREMELY-IMPORTANT>
If there is even a 1% chance an SDD skill applies, you MUST invoke it BEFORE any response — including clarifying questions.
</EXTREMELY-IMPORTANT>

# SDD Workflow

## Overview

Entry point for SDD. Classify, then route. Details: [routing.md](routing.md).

<examples>
<example>
<context>User opens a conversation in a repository that has no CLAUDE.md and no docs/specs/ directory.</context>
<correct>Not an SDD project. Announce sdd-workflow does not apply; proceed with default behaviour.</correct>
<incorrect>Invoke sdd-workflow and route to SDD skills anyway.</incorrect>
</example>
<example>
<context>User says "add a --json flag to the export command."</context>
<correct>Before the first question, state: "I'm classifying this as bounded — say so if you see it as spike or architectural." Then proceed on the bounded path.</correct>
<incorrect>Ask design questions with no stated classification.</incorrect>
</example>
</examples>

## When to Use

Every SDD conversation, from the start.

## Classify First

If the active spec's `progress.md` last `Phase:` line is not `finish — complete`, follow "Resume from progress" in `routing.md` instead of classifying. Otherwise, before the first question, state one classification and invite override: spike, bounded, or architectural.

| Path | Meaning | Flow |
|------|---------|------|
| spike | Question to answer | Answer or recommendation only; no committed changes |
| bounded | Small, clear, contained change | Approved one-page mini-spec → Native execution → final review → evidence → merge gate. No spec-challenger, no plan.md |
| architectural | Cross-cutting or hard to reverse | Full pipeline: brainstorm/specify → plan → execute → review → merge |

- Ambiguous → take the heavier path.
- Paths upgrade mid-task (announce it) but never downgrade.

## Quick Reference

| Situation | Invoke |
|-----------|--------|
| Fuzzy idea or open technical decision | `sdd-superpowers:sdd-brainstorm` |
| Clear idea | `sdd-superpowers:sdd-specify` |
| Spec approved | `sdd-superpowers:sdd-plan` |
| Plan approved | `sdd-superpowers:sdd-execute` |
| Change to an approved spec | `sdd-superpowers:sdd-spec-update` |
| Implementation complete, or "review this" | `sdd-superpowers:sdd-review` |
| Error or unexpected behavior | `sdd-superpowers:systematic-debugging` |
| About to claim done | `sdd-superpowers:verification-before-completion` |
| Merge decision | `sdd-superpowers:finishing-a-development-branch` |
| Review feedback received | `sdd-superpowers:receiving-code-review` |
| Ending a session | `sdd-superpowers:session-wrap` |
| Git operation / custom skill | `sdd-superpowers:using-git` / `sdd-superpowers:sdd-integrations` |

Announce before invoking a skill.

## Custom Skill Integrations

If a completed skill's result carries `additionalContext` naming a registered custom integration, ask the user to confirm before invoking it — one skill, one confirmation at a time. Declining or failure never blocks the workflow.

## Constraints

- Does NOT apply to repositories without CLAUDE.md and docs/specs/
- Does NOT replace the user's explicit instructions

## Error Handling

- **Non-SDD repository**: Announce this skill does not apply; proceed by default.
- **Several skills apply**: Invoke the highest-priority one per Quick Reference.
- **User requests gate bypass**: Name the gate; redirect to the correct SDD skill.
