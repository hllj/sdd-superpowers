---
name: writing-skills
description: Use when creating a new skill, editing an existing skill, or checking that a skill works before release
---

# Writing Skills

Skills are TDD for process documentation: watch an agent fail without the skill, then write only what fixes that failure.

## Steps

1. Run a pressure scenario with a subagent and no skill. Record the exact rationalizations and failures (RED).
2. Write the minimal SKILL.md that addresses those failures: frontmatter, one H1, `## Steps` (numbered), `## Gates` (one line per hard rule), `## References` (one line per file, saying when to read it).
3. Keep the `description` to triggering conditions starting "Use when"; never summarize the workflow in it.
4. Stay within the word limits in `.claude/rules/skill-writing.md`. Move detail into `references/` or `templates/`.
5. Re-run the scenario with the skill (GREEN). Close each new loophole explicitly and re-run (REFACTOR).
6. Run `sdd lint skills` and fix every finding.

## Gates

- No skill without a failing baseline scenario first.
- A skill states each rule once; other skills name the owner instead of restating it.
- Skills are reusable guides, never narratives of one session.

## References

- `anthropic-best-practices.md`: read for Anthropic's official authoring guidance.
- `testing-skills-with-subagents.md`: read before writing pressure scenarios.
- `persuasion-principles.md`: read when a discipline skill is being rationalized away.
- `graphviz-conventions.dot`, `render-graphs.js`: read only when a flowchart is truly needed.
- `examples/CLAUDE_MD_TESTING.md`: read for a worked testing example.
