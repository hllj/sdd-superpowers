---
date: 2026-12-05
spec: "032"
tags: [dogfood, testing, skills, agents]
---

# Lesson: Live skill coverage finds what structural tests and review miss

## Context

Feature 032 (lean plugin rewrite, v6.0.0) had passed three checks:

- the structural and CLI test suite, 21/21;
- one opus review with a fix pass;
- scripted plus end-to-end dogfood runs E1 and E2.

Before finishing, the user asked for every skill to run live at least once. That became the headless coverage runs C1–C6 in `docs/specs/032-lean-plugin-rewrite/dogfood.md`.

## What happened

The E1/E2 runs had covered only 7 of the 13 skills and 1 of the 3 agents. The coverage runs reached the rest, and found two Important defects that no earlier check had caught:

1. **sdd-review set PASS at 5/9 hand-enumerated branches (56%) against a 90% threshold.** The skill's Gate said a Ruling cannot satisfy the threshold. Its reference file said that for unsupported coverage, PASS needs all enumerated branches "resolved" by a test or a Ruling. The structural tests only checked that the Gate keyword existed.
2. **Parallel-mode implementers could not write their report.** `sdd brief` handed out a path in the main checkout, and Claude Code confines worktree-isolated agents to their worktree. Native mode, which every earlier run used, never exercises that path.

Two minor gaps also showed up. A plain bug report never reached systematic-debugging. The integration step force-removed worktrees.

## What to do next time

1. Before releasing a skill rewrite, drive every skill and agent live at least once in a throwaway project.
2. Deliberately pick scenarios that force the less common branches: Parallel mode, the unsupported coverage format, change mode, init and debugging.
3. Track coverage as a skill-by-skill table.
4. When a skill's Gate and its reference describe the same rule, add a structural test that the reference does not weaken the Gate.

## Signals to watch for

- The dogfood runs all took the same mode (for example, every run chose Native).
- A rule is stated in a Gate and then elaborated in a reference file.
- A path is handed to a subagent that runs in isolation.
