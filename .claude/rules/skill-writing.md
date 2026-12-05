# Skill Writing Rules

✓ Every SKILL.md opens with YAML frontmatter holding `name` and a single-line `description`. Add `model`/`effort` only where a skill is deliberately pinned, and `allowed-tools` only where a skill injects a command. Total frontmatter under 1024 chars.
✓ The `description` starts with `"Use when..."` and describes triggering conditions, never the internal workflow.
✓ The body has exactly one `# Heading`, then `## Steps` (numbered), `## Gates` (one line per hard rule) and `## References` (one line per file, saying when to read it). Never skip heading levels.
✓ Word limits: SKILL.md at most 250 words; `test-driven-development`, `systematic-debugging` and `verification-before-completion` at most 300; each `references/*.md` at most 800. `templates/` is exempt.
✓ State each rule once, in its owning skill. Other skills name the owner instead of restating it.
✓ Phrase every `sdd` call as an agent step and report results in plain language. Never tell the user to run `sdd`.
✓ Put searchable error messages, symptoms, tool names and synonyms early.
✓ Use Graphviz/dot flowcharts only for non-obvious branching decisions. Use numbered lists for linear steps, tables for reference lookup.
✗ No `<examples>` blocks, "When to Use", "Constraints" or "Error Handling" sections, and no "REQUIRED READING" markers.
✗ Never reference other skills with `@path/to/file.md`; reference by skill name only (e.g., `sdd-superpowers:test-driven-development`).
✗ Never narrate how a problem was solved in a specific session; skills are reusable guides, not session logs.
