# ADR-031-per-spec-progress-log: One Append-Only `progress.md` per Spec, Spanning Every Phase

**Status:** Accepted
**Date:** 2026-12-04
**Feature:** 031-per-spec-progress-handoff

## Context

Feature 030 added a committed `docs/specs/NNN/ledger.md`, adapted from the superpowers `progress.md` ledger. It records wave checks, task completions, rulings, and review fixes, but only for `sdd-execute` and `sdd-review`. Brainstorm, specify, plan, and finish leave no trace there. No hook reads the ledger, so a fresh session or a compacted context cannot tell which phase a spec is in or what should happen next. `session-wrap` does not read it either.

The PRD requires three things:

1. Resume and handoff: a new session knows the phase and the next action without re-reading the conversation.
2. Cheap reads from hooks that must finish in under 5 seconds.
3. A stable record of rulings, blockers, fix rounds, and findings that a later self-improvement feature (032) can parse across all specs.

## Options Considered

### Option A: Extend `ledger.md` in place

Keep the file name. Add typed line prefixes and phase lines, and derive the current status from the last `Phase:` and `Handoff:` lines.

**Pros:** No rename. Existing tooling (`review-package.sh`, tests, skills) keeps working.
**Cons:** "Ledger" names an execute-time artifact, not a lifecycle record, which misleads readers. It also diverges from the upstream superpowers term the idea comes from.

### Option B: Mutable `progress.md` snapshot plus append-only `ledger.md`

**Pros:** The current status can be read directly, with no derivation.
**Cons:**

- Two files can drift apart.
- Rewriting the snapshot destroys history, which is exactly the data 032 needs.
- Rewrites conflict when worktree branches integrate.

### Option C: Rename to `progress.md` and extend it to every phase (chosen)

`docs/specs/NNN-slug/progress.md` is committed and append-only. Its first line is the identity line `# SDD progress — spec: docs/specs/NNN-slug/`. Every later line starts with exactly one prefix: `Phase:`, `Task <id>:`, `Wave <n>:`, `Ruling:`, `BLOCKED:`, `Fix:`, `Finding:`, `Handoff:`. The current status is derived, never stored: it is the last `Phase:` line plus the last `Handoff:` line. Only the controller session writes the file. Hard rename with no `ledger.md` read fallback.

**Pros:**

- One source of truth across the whole lifecycle.
- Append-only, so worktree integration never conflicts on it.
- Hooks read it with `grep`/`tail`.
- The name matches its purpose and the upstream term.
- The line grammar is a stable contract for 032.

**Cons:**

- Breaking rename of a skill-visible artifact, so a MAJOR version bump.
- Any in-flight `ledger.md` in another project is no longer read.
- About 13 files must change in one release.

## Decision

**We chose Option C.** Resume is the PRD's first priority. A lifecycle-wide, append-only file whose status is derived from its last lines is the cheapest correct thing a hook can read. The history it keeps is the input 032 needs. The user accepted the breaking rename, because `ledger.md` shipped only in v4.0.0 and has one instance (spec 030).

## Consequences

- `docs/specs/030-lean-parallel-evidence-pipeline/ledger.md` is moved with `git mv` to `progress.md`, with its content kept verbatim. Legacy prefixes (`Final:`, `Evidence:`, `User approval`) are not rewritten. New lines use the eight prefixes only.
- Every reference to `ledger.md` and "ledger" as the artifact name in `skills/`, `agents/`, `scripts/`, `tests/`, `README.md`, and `docs/contributing.md` changes to `progress.md` and "progress log". ADR 030 texts stay as historical records.
- Plugin version bumps MAJOR to 5.0.0.
- The line grammar becomes a contract. Adding a prefix is MINOR. Renaming or removing one is MAJOR and breaks 032.
- Implementer and other subagents never write `progress.md`. Their results reach it only through the controller.
- If this ADR is superseded, the hook library `scripts/hooks/lib/progress.sh` and every phase skill's write step must change together.
