---
name: project-sdd-roadmap-next
description: Roadmap as of 2026-12-05 — 6.0.0 released; 033 was process gate fixes (PR 73); sdd-retro moves to 034; cost group, behaviour evals and deferred Minors remain
metadata:
  type: project
---

State on 2026-12-05:

- 5.0.0 (specs 031 and 032: lean skills, `bin/sdd`, named agents) and 6.0.0 (gate and hook fixes) are released.
- **033** was used for process gate fixes, not `sdd-retro`: PR hllj/sdd-superpowers#73, open when this was written. It supersedes PR 60 (credit `qoole`). Replying to or closing PR 60 needs the user's separate approval.

Remaining backlog, none of it requested yet:

- Decide whether the 033 changes ship as a patch release.
- Cost: model pins per skill, repeated full-suite runs, no token measurement.
- Behaviour evals and cost metrics.
- **034 `sdd-retro`:** scan every spec's `progress.md`, cluster `Ruling:`/`BLOCKED:`/`Fix:`/`Finding:` lines, and propose memory, rules, steering edits or draft skills, each approval-gated. Idea inspired by poteto's pstack.
- README note on conflicts with the `superpowers` plugin.
- Six Minor review findings deferred from 033 (listed in its `progress.md` as M3–M8).

**Why:** the user wanted a minimal, working plugin before adding self-improvement.

**How to apply:** treat the progress-line grammar as a contract (renaming or removing a prefix is MAJOR). Check PR 73's state before relying on this entry.
