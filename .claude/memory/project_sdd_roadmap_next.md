---
name: project-sdd-roadmap-next
description: Roadmap as of 2026-12-05 — 6.0.1 released (includes 033 process gate fixes); sdd-retro is 034; cost group, behaviour evals and deferred Minors remain
metadata:
  type: project
---

State on 2026-12-05:

- 5.0.0 (specs 031 and 032: lean skills, `bin/sdd`, named agents), 6.0.0 (gate and hook fixes) and 6.0.1 are released.
- **033** was used for process gate fixes, not `sdd-retro`: merged in PR hllj/sdd-superpowers#73 and released as 6.0.1. PR 60 is answered and closed as superseded.
- On this machine, this repo, MinerU and study-buddy run 6.0.1; learning-bot/web-app is still on 2.10.0 (the user chose not to include it).

Remaining backlog, none of it requested yet:

- Cost: model pins per skill, repeated full-suite runs, no token measurement.
- Behaviour evals and cost metrics.
- **034 `sdd-retro`:** scan every spec's `progress.md`, cluster `Ruling:`/`BLOCKED:`/`Fix:`/`Finding:` lines, and propose memory, rules, steering edits or draft skills, each approval-gated. Idea inspired by poteto's pstack.
- README note on conflicts with the `superpowers` plugin.
- Six Minor review findings deferred from 033 (listed in its `progress.md` as M3–M8).

**Why:** the user wanted a minimal, working plugin before adding self-improvement.

**How to apply:** treat the progress-line grammar as a contract (renaming or removing a prefix is MAJOR).
