# SDD Update: Full Process Reference

> Complete classification guide, artifact update procedures, and version header format. See [SKILL.md](SKILL.md) for the summary.

## Step 1: Clarification Dialogue

Never classify a change until the intent is unambiguous. Ask one question at a time.

**Required answers before classifying:**
- What is the OLD behavior or missing piece?
- What is the NEW or ADDED behavior?
- Does this contradict, extend, or clarify an existing requirement?
- What are the acceptance criteria for the new behavior?

**Stop asking when:** the change can be written as a testable acceptance criterion with clear pass/fail.

If any clarification leads to more ambiguity, mark the item `[NEEDS CLARIFICATION]` and surface it to the user before proceeding.

---

## Step 2: Classify the Change

Read the current `spec.md` before classifying. The classification depends on what the spec currently says, not what you assume it says.

### PATCH — `0.0.x`

**Triggers:**
- A requirement was vague; now it's precise (same intent, clearer wording)
- A missing example is added to an existing requirement
- A typo or contradiction between two sentences in the spec is fixed
- An `[NEEDS CLARIFICATION]` item is resolved without changing scope

**Test:** Could a developer who already built to the old spec make zero code changes and still pass the new spec? If yes → PATCH.

**Downstream:** Update `spec.md` only. Bump version. No plan or task changes needed.

---

### MINOR — `0.x.0`

**Triggers:**
- A new user story is added
- A new Functional Requirement (FR-N) is added
- A new acceptance criterion is appended to an existing story
- Scope is extended without removing anything already approved

**Test:** Does this require new code that doesn't exist yet, without invalidating existing code? If yes → MINOR.

**Downstream:**
1. Update `spec.md` — add the new requirement in the correct section
2. Update `plan.md` — add or extend phases that address the new FR
3. Add new `### Task <N>` blocks to `plan.md` for the new behavior; mark them with `[NEW vX.Y.0]`
4. Do NOT re-open completed tasks unless the new requirement changes their behavior

---

### MAJOR — `x.0.0`

**Triggers:**
- An existing requirement is removed, replaced, or fundamentally rewritten
- The architecture changes (different data model, different API contract, different component boundary)
- A previously approved design decision is reversed
- A new requirement contradicts something already implemented

**Test:** Would a developer who built to the old spec need to delete or rewrite existing code? If yes → MAJOR.

**Downstream:**
1. Update `spec.md` — update/remove affected requirements; strike through nothing, rewrite sections
2. Review `plan.md` — identify phases that implement the changed requirement; flag or rewrite them
3. Review the `plan.md` task blocks — mark invalid ones `[INVALIDATED vX.0.0 — <reason>]` and note them in `progress.md`; rewrite or add task blocks for the new behavior
4. Flag in-progress code — list files that implement the invalidated requirement; surface to user before continuing

---

## Step 3: Update spec.md

### Version Header Format

Add a `Version` field to the spec frontmatter:

```markdown
# Feature NNN: <Feature Name>

**Status:** Approved
**Version:** 1.2.0
**Created:** YYYY-MM-DD
**Last Updated:** YYYY-MM-DD
**Branch:** `NNN-<feature-slug>`
```

### Changelog Block (append after frontmatter)

```markdown
## Changelog

| Version | Date | Change |
|---------|------|--------|
| 1.0.0 | YYYY-MM-DD | Initial approved spec |
| 1.1.0 | YYYY-MM-DD | Added FR-5: <short description> |
| 2.0.0 | YYYY-MM-DD | Rewrote FR-2: replaced X with Y — <reason> |
```

### When editing requirements

- **PATCH/MINOR additions:** Add new content in the appropriate section. Do not remove existing text.
- **MAJOR changes:** Rewrite the affected section completely. Record the old version in the Changelog row with a brief description.
- **Never:** leave contradictory requirements in the spec after a MAJOR bump. Resolve the contradiction explicitly.

---

## Step 4: Update plan.md (MINOR and MAJOR only)

1. Re-read the current `plan.md` before editing
2. Identify phases that implement the changed/added requirements
3. **MINOR:** Append a new phase or extend an existing phase for the new FR. Mark it: `Phase N (added v1.1.0):`
4. **MAJOR:** Rewrite affected phases. Mark invalidated phases: `~~Phase N~~ (invalidated v2.0.0 — see Phase M)`
5. Add a `Plan Changelog` section at the bottom if it doesn't exist:

```markdown
## Plan Changelog

| Version | Phase | Change |
|---------|-------|--------|
| 1.1.0 | Phase 4 | Added: implements FR-5 |
| 2.0.0 | Phase 2 | Rewrote: new architecture for FR-2 |
```

---

## Step 5: Update plan.md Task Blocks and progress.md (MINOR and MAJOR only)

Work units are the `### Task <N>` blocks in `plan.md`; progress is the `progress.md` beside it (`Task <N>: complete` lines). There is no separate task file.

### MINOR: Add new task blocks

Append a new `### Task <N>: [NEW v1.1.0] <name>` block at the end of the affected wave in `plan.md`, with the same fields as every other block (Files, Interfaces, Test cases, Implements, Depends on, Wave). Tasks that already have a `Task <N>: complete` progress line stay complete.

### MAJOR: Handle invalidated task blocks

1. For each task block whose requirement changed, mark its heading `[INVALIDATED v2.0.0 — <reason>]` in `plan.md`.
2. Add replacement `### Task <N>: [REWRITE v2.0.0] <name>` blocks for the new behavior, then re-derive the waves.
3. Append a `Ruling:` line to `progress.md` naming each invalidated task and why (the old `Task <N>: complete` lines are never rewritten).

---

## Step 6: Flag In-Progress Code (MAJOR only)

Before the user confirms the MAJOR bump, surface the files at risk:

> "This MAJOR bump invalidates the following already-implemented behavior:
> - `src/foo.py` — implements old FR-2 (`old_function`)
> - `tests/test_foo.py` — tests old FR-2 behavior
>
> These will need to be rewritten. Proceed?"

Do NOT delete or modify these files until the user confirms. After confirmation, mark their task blocks for rewrite in `plan.md`.

---

## Step 7: Resume Rules

After propagating all changes:

| Bump | Where to resume |
|------|----------------|
| PATCH | Continue exactly where you left off |
| MINOR | Complete all existing tasks first, then execute new task group |
| MAJOR | Stop current execution; re-run `sdd-superpowers:sdd-plan` for affected phases, then `sdd-superpowers:sdd-execute` to resume |

---

## Rules

**Spec first, always:** Never update plan or tasks before the spec is updated and the version is bumped.

**No silent changes:** Every change is recorded in the spec Changelog. No requirement is removed without a Changelog entry explaining why.

**User confirms scope:** Before propagating any MINOR or MAJOR change, present the impact summary and get explicit confirmation.

**Don't over-classify:** A "clarification" that adds a new acceptance criterion is MINOR, not PATCH. Classify conservatively — it's safer to bump higher than to under-classify and miss downstream impact.

**Don't under-classify:** A MAJOR change disguised as "just a small wording change" that contradicts the architecture is still MAJOR. Read what the spec currently says before deciding.

## Progress Log

### Progress lines

A spec update is not a phase: append no `Phase:` line. Append one `Ruling:` line to `progress.md` once the user accepts the version bump:

1. `Ruling: spec <PATCH|MINOR|MAJOR> v<X.Y.Z>: <change> — <why> — <cost if wrong>`
2. Fields are separated by ` — `; write `;` or `-` inside free text, never ` — `.
