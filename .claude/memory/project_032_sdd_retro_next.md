---
name: project-032-sdd-retro-next
description: Feature 032 (sdd-retro, the Self-Improvement loop) is the planned follow-up to 031; it mines progress.md across specs and depends on 031's line grammar staying stable
metadata:
  type: project
---

The user's goal is a "Self-Improvement Agent". It was split into two features:

- **031 (done, PR hllj/sdd-superpowers#64, v5.0.0):** a per-spec append-only `docs/specs/NNN/progress.md` with 8 typed prefixes. Hooks inject it, `sdd-workflow` resumes from it, and `session-wrap` drafts handoffs.
- **032 (next):** an `sdd-retro` skill that will:
  - scan every spec's `progress.md`;
  - cluster recurring `Ruling:`, `BLOCKED:`, `Fix:` and `Finding:` lines;
  - propose memory entries, `.claude/rules/*`, steering edits, or draft skills (via `writing-skills`), each one approval-gated.

**Why:** 032 needs history from several specs, and 031 produces that history. The PRD for 031 lists 032 under Out of Scope (Deferred).

**How to apply:**
- Start 032 with `sdd-brainstorm`, using 031's `prd.md` Out of Scope and `docs/lessons/` as input.
- Treat the 031 grammar as a contract. Renaming or removing a prefix or a required field is a MAJOR change.
- The first concrete input is 031's own `progress.md`. Its candidate improvement is a write-time grammar check on `progress.md`; see the lesson `2026-12-04-progress-lines-break-grammar-by-hand`.
