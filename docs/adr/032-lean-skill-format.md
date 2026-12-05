# ADR-032-lean-skill-format: Lean SKILL.md Shape and Consolidation to 13 Skills

**Status:** Accepted
**Date:** 2026-12-04
**Feature:** 032-lean-plugin-rewrite

## Context

v5.0.0 ships 18 skills.

- **Total size.** The SKILL.md files alone hold about 16,000 words. 11 of them sit at the 495–505-word limit.
- **No real progressive disclosure.** Almost every SKILL.md ends with "REQUIRED READING: reference.md", so each invocation loads both files.
- **Mandatory boilerplate.** Lint `tests/016-verify-skill-structure.sh` requires an `<examples>` block, Constraints, and an Error Handling entry for "User requests gate bypass" in every skill.
- **Duplicated rules.** The same rule appears in several places:
  - `sdd-execute` and `subagent-driven-development` repeat the status handling, model escalation and dispatch contents.
  - `sdd-review` and `receiving-code-review` repeat the one-fix-pass and RED→GREEN rules.
  - The Step 0 steering block is copied into 6 reference files.
- **Content drift.** Several references have gone stale, including "Step 5.4", `Final:` lines and "tasks/phases". One duty has no owner: sdd-specify says sdd-execute creates the feature branch, and sdd-execute does not.

The PRD asks for a minimal plugin that keeps the SDD core: classification, the phase pipeline, hard gates, `progress.md`, and single review with evidence. The minimal style is inspired by poteto's pstack:

- skills of about 200 words;
- "keep only prose that changes a decision";
- lessons encoded in structure (scripts, lint) rather than more text.

## Options Considered

### Option A: Keep 18 skills, trim text only

**Pros:** Every skill name stays the same, so the change needs no MAJOR bump for renames. Least churn.
**Cons:** Pairs that duplicate each other stay duplicated, and the duplicates will drift apart again. The router still has 18 targets. The "two places, one rule" drift continues.

### Option B: Lean shape plus consolidation to 13 skills (chosen)

The merges:

- `subagent-driven-development` goes into `sdd-execute`.
- `receiving-code-review` goes into `sdd-review`.
- `sdd-spec-update` goes into `sdd-specify`.
- `using-git` is split: worktree and commit rules go to `sdd-execute`, merge and cleanup rules go to `finishing-a-development-branch`.
- `writing-skills` moves to this repo's `.claude/skills/`, so it is no longer shipped.

Every SKILL.md has the same shape:

- frontmatter;
- one H1;
- `## Steps` as a numbered list;
- `## Gates` with one line per hard rule;
- `## References`, one line per file saying when to read it.

The target is 150–250 words, with a hard limit of 250 (300 for discipline skills). Detail lives in small `references/*.md` topic files of at most 800 words, read on demand. Artifacts live in `templates/`.

**Pros:**

- Each rule is stated in exactly one place.
- Load cost drops sharply.
- Each skill still has its own distinct trigger.

**Cons:**

- Five skill names disappear, which is a breaking change (MAJOR 6.0.0).
- Merged skills have two triggers in their descriptions.
- Every skill is rewritten in one release.

### Option C: Router plus many principle leaves (pstack-style)

**Pros:** The smallest files.
**Cons:**

- The phase pipeline would need a redesign.
- Gates spread across many leaves are easier to skip.
- pstack has no hard gates, and SDD depends on them.

## Decision

**We chose Option B.** It removes the duplication that causes drift, which the inventory showed in 4 skill pairs. It also keeps one clear trigger per lifecycle step, so auto-invocation stays reliable. Option C would weaken the gates, which the PRD says must survive.

Two smaller decisions follow from this one:

- Lint 016's boilerplate requirements are dropped.
- Structure is enforced by `sdd lint skills` instead (ADR 032-sdd-cli).

## Consequences

- The skills `subagent-driven-development`, `receiving-code-review`, `sdd-spec-update`, `using-git` and `writing-skills` no longer exist in the shipped plugin. CHANGELOG lists them under BREAKING.
- `.claude/rules/skill-writing.md` is rewritten to the new shape.
- Discipline skills (`test-driven-development`, `systematic-debugging`, `verification-before-completion`) keep their Iron Law, core steps and a short Red-flags list in SKILL.md. Rationalization tables move to references. The `test-pressure-*` files are deleted.
- 033 (`sdd-retro`) drafts skills using the repo-local `writing-skills`. In user projects it must fall back to plain guidance.
- If this ADR is superseded, `sdd lint skills` and the skill-writing rule must change with it.
