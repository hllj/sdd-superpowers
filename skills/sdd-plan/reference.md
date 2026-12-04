# SDD Plan: Full Process Reference

> Complete planning procedure, templates, and quality rules. See [SKILL.md](SKILL.md) for the summary.

## Step 0: Load Steering Context

Scan `.claude/memory/steering/` for `.md` files whose `loaded-by` frontmatter includes `sdd-plan`. Read each matched file and incorporate its content as context before producing any user-facing output. Loading is silent — no announcement to the user.

If `.claude/memory/steering/` does not exist, or no files contain `sdd-plan` in `loaded-by`, proceed without change.

Rescan on every invocation — custom files added after init are discovered automatically.

## Prerequisites

Before planning:
1. `docs/specs/<NNN>-<feature-slug>/spec.md` must exist and be approved
2. One or more `docs/adr/<NNN>-*.md` files should exist if technical decisions were made during brainstorming
3. No `[NEEDS CLARIFICATION]` markers should remain in the spec

Once prerequisites are confirmed, call `EnterPlanMode`. Steps 1–4 below (reading inputs, checking gates, drafting the plan) all happen inside Plan Mode — nothing is written to `docs/specs/.../plan.md` until the draft is approved (see Step 4).

If `EnterPlanMode`/`ExitPlanMode` are unavailable in the current environment: skip them, but do not skip approval. Present the completed draft as a normal message and get explicit user approval before writing anything to disk — the gate is "no unapproved write," not "must use Plan Mode."

## Step 1: Read All Inputs

Read in order:
1. `docs/specs/<NNN>-<feature-slug>/spec.md`
2. Any `docs/adr/<NNN>-*.md` files (if they exist)
3. Any existing project architecture docs or CLAUDE.md

Map each functional requirement to a technical component. If a requirement has no obvious technical home, flag it before planning.

## Step 2: Pre-Implementation Gates

Validate these gates. Document any failures as a Complexity Tracking note under the specific task where the violation occurs.

**Simplicity Gate:**
- [ ] Can this be implemented with ≤3 major components/modules?
- [ ] Are we building only what the spec requires (no future-proofing)?
- [ ] If adding a new dependency, is it truly necessary?

**Anti-Abstraction Gate:**
- [ ] Are we using framework features directly rather than wrapping them?
- [ ] Is there a single, canonical model representation (no parallel DTO/entity/view model chains)?

**Integration-First Gate:**
- [ ] Are API contracts defined before implementation starts?
- [ ] Are contract tests written before implementation code?

If a gate fails and the complexity is genuinely justified, document why in that task's Complexity note.

## Step 3: Place Design Content in the Spec

Data-model and API contract content lives in the spec's Design and Contracts section. Do not create separate plan artifacts for it; reference the spec instead.

## Step 4: Write the Main Plan

Draft `docs/specs/<NNN>-<feature-slug>/plan.md`. See [template.md](template.md) for the canonical structure. Fill in every task.

Wave rule: tasks share a wave only if their file sets are disjoint and they consume only interfaces committed in an earlier wave. Wave 0 is the only place fenced code is allowed: real interface stubs and failing contract tests. Every later task carries Files, Interfaces, Test cases, Implements, Depends on, and Wave, with no implementation or test code.

Once the draft has passed Step 5 (Self-Review) and Step 6 (Verification Gate), call `ExitPlanMode` to request approval. Only after approval, write `plan.md` to disk.

## Step 5: Self-Review

Check the plan against the spec:

**Structural compliance:** Does `plan.md` follow `template.md` in order (header → Global Constraints → Review Focus → Wave 0 → task waves → integration verification)? Does every task carry Files, Interfaces, Test cases, Implements, Depends on, and Wave? Fix missing or reordered sections.

**Spec coverage:** Every FR and acceptance criterion (`AC-N.M`) maps to a task. List unmapped ones as gaps and cover them before the plan is complete.

**Traceability check:** Every technical decision has a spec requirement driving it. Flag decisions without spec backing.

**Placeholder scan:** These are plan failures:
- Missing signatures in Interfaces
- Missing test cases for a task
- "Handle edge cases" without named cases
- References to interfaces not defined in Wave 0 or an earlier task
- "TBD", "TODO", "implement later"

Missing implementation code is NOT a failure. Implementation code and test code outside Wave 0 are forbidden.

**Interface consistency:** Consumes and Produces signatures match across tasks.

**Review Focus:** At most 5 entries, each pinned by a named test case in the owning task.

Fix issues inline before presenting to the user.

## Step 6: Verification Gate

Before claiming the plan is ready, confirm:
- [ ] Every FR in spec has a corresponding task
- [ ] Every task lists the FR/story it implements
- [ ] `plan.md` has Global Constraints and at most 5 Review Focus entries
- [ ] Every task has Interfaces with exact signatures and named Test cases
- [ ] Zero placeholders remain
- [ ] No fenced code outside Wave 0
- [ ] Pre-implementation gates documented

**Do not say "plan complete" without passing this gate.**

## Step 7: Handoff

Save `plan.md`, then offer two execution modes and recommend one with a one-sentence reason drawn from the plan:

- **Parallel** — implementer subagents per task, one worktree per task in multi-task waves.
- **Native** — this session implements the plan itself, then one final review.

> "Plan complete: `docs/specs/NNN-feature/plan.md`. Recommend **<mode>** because <reason from the plan>. Run `sdd-superpowers:sdd-execute` to begin."

## Plan Quality Rules

**AC traceability in task blocks:** Every task includes `**Implements:** FR-1, FR-2 | **Satisfies:** AC-1.1, AC-2.3`, using the `AC-N.M` IDs from `spec.md`.

**Test cases are named and concrete:** Each is a name plus Given/When/Then and an expected result, not "write tests for the above".

**Exact signatures:** Interfaces list exact function and type names with parameter and return types, since an implementer subagent sees only its own task text.

**Exact commands with expected output:** The suite command in Global Constraints names the command and its expected result.

## Progress Log

### Progress lines

Bookkeeping only. Line grammar and the shared re-entry and no-duplicate-`started` rules: `sdd-workflow/routing.md` ("Progress log rules"). `progress.md` already exists from the earlier phases.

1. On entering this skill, append `Phase: <phase> — started — <date>` with phase `plan`, unless the last `Phase:` line is already `plan` and `started`.
2. When the user approves `plan.md`, append `Phase: <phase> — complete — <date>` with phase `plan`.
