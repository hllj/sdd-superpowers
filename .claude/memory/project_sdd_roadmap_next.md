---
name: project-sdd-roadmap-next
description: Roadmap after 031 — 031 and 032 ship together as 5.0.0 (PR hllj/sdd-superpowers#66), 033 is sdd-retro (Self-Improvement loop), built on the slimmed skills
metadata:
  type: project
---

- **031 (done; PR hllj/sdd-superpowers#64 closed, its commits ship in #66 as part of 5.0.0):** per-spec append-only `docs/specs/NNN/progress.md`, 8 typed prefixes, hooks inject it, `sdd-workflow` resumes from it, `session-wrap` drafts handoffs.
- **032 (done, PR hllj/sdd-superpowers#66, released together with 031 as 5.0.0 because 5.0.0 never shipped and upstream is at 4.0.0; spec docs still say v6.0.0):** lean rewrite. Decided 2026-12-04 after a full plugin review (inspired by poteto's pstack, keeping SDD's core pipeline and gates):
  - Skills: "Lean core", about 10–11 skills. Merge `subagent-driven-development` into `sdd-execute` and `receiving-code-review` into `sdd-review`. Move dev-only material (`writing-skills`, the `test-pressure-*` files) out of the shipped set. SKILL.md is about 150–250 words with small on-demand reference files and no blanket "REQUIRED READING". Drop the mandatory `<examples>`/Error Handling skeleton from lint 016.
  - CLI: a `bin/sdd` on PATH. Subcommands: `status`, `progress add` (validates the grammar when the line is written), `brief <plan> <task>`, `review-package`, `next-number`, `evidence-check`. Skills may inject `` !`sdd status` ``.
  - Agents: keep the 3 named agents, each with a `tools` restriction. Rewrite `code-reviewer` around the review package. Every dispatch sends a one-line context, a brief path, and a report path, and gets back a reply under 15 lines. SubagentStart gets a matcher so it fires only for the 3 SDD agents.
  - Hooks: keep all 8. Simplify their internals only, including the 143-line tokenizer in the merge gate.
  - Tests: replace the prose-grep contract tests with a structural lint (frontmatter, word counts, links resolve, each gate present) and behaviour tests for `bin/sdd`. Hook tests stay.
  - Process: the full SDD pipeline on a branch cut from master after PR #64 merges.
- **033: `sdd-retro`.** Scans every spec's `progress.md`, clusters `Ruling:`/`BLOCKED:`/`Fix:`/`Finding:` lines, and proposes memory, rules, steering edits or draft skills, each approval-gated.

**Why:** the user wants a minimal plugin before adding self-improvement, so that retro is built on the new structure instead of being rewritten.

**How to apply:** start 032 with `sdd-brainstorm`, using this entry as the PRD input. Treat the 031 progress grammar as a contract, because renaming or removing a prefix is MAJOR. Do not start 033 until 032 is merged.
