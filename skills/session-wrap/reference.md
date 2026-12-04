# Session Wrap Reference

Detail moved out of `SKILL.md`. Read when running Deep Mode, resolving errors, or drafting the handoff.

## Deep Mode Details

### Memory Phase

Scan for facts that are non-obvious from code or git history. `Ruling:`/`BLOCKED:`/`Fix:`/`Finding:` lines added this session (`git diff HEAD -- <progress.md>` plus this session's commits) are sources for memory candidates, in addition to drafting the handoff. Group by type, omit empty groups:

| Type | What to scan for |
|------|-----------------|
| `feedback` | Approach corrections or validations the user gave |
| `project` | Status, goal, or deadline changes that occurred |
| `user` | New preferences or expertise observed |
| `reference` | External resources, tools, or docs encountered |

For each candidate, present: type, slug, rationale, and body (Why + How to apply). Ask: Approve, Edit, or Skip? On approval, write `.claude/memory/<slug>.md` and add to `MEMORY.md`. Warn before overwriting an existing slug.

**If no candidates found:** Report "No memory candidates found" and proceed to the lesson phase.

### Lesson Phase

Scan for narrative learnings worth referencing in future specs or plans. `Ruling:`/`BLOCKED:`/`Fix:`/`Finding:` lines added this session (`git diff HEAD -- <progress.md>` plus this session's commits) are sources for lesson candidates, in addition to drafting the handoff. Look for:

- Decisions that required non-obvious reasoning
- Approaches that failed before the working solution was found
- Surprises or constraints discovered during implementation
- Insights that would change how future specs or plans are written

Present each candidate using the lesson template (see `templates/lesson.md`).

**On approval:** If `docs/lessons/` does not exist, create it. Write to `docs/lessons/YYYY-MM-DD-<slug>.md`.

**If no candidates found:** Report "No lesson candidates found."

### Closing Summary

Report "N memories written, M lessons written." If files were written, suggest: `chore(memory): capture session learnings`. Add `handoff written` or `handoff skipped` when a Handoff group was offered.

## Error Handling Details

- **Memory slug collision**: Warn before overwriting; ask whether to overwrite, rename, or skip.
- **No candidates found in either phase**: Report "Nothing worth saving found this session" and close without prompting.
- **User requests gate bypass**: The gate is "no memory, lesson, or handoff write without explicit user approval." Explain that skipping approval risks writing candidates the user never reviewed. Offer Quick Mode's "Save all" as a faster path that still keeps them in control.

## Handoff Details

Candidate sources for the drafted line:

- `Ruling:`, `BLOCKED:`, `Fix:`, and `Finding:` lines from `git diff HEAD -- <progress.md>`, which shows what this session added and has not yet been committed.
- This session's commits touching the spec directory.

Only this session's events count. Lines committed before the session started are not candidates.

### Progress lines

Append exactly one line to the active spec's `progress.md`, only after "Save all" or a Select naming the handoff:

- `Handoff: <phase|none> — done: <…> — next: <…> — open: <…|none>`

Rules:

1. Use `none` for the phase when no phase was active.
2. Suppress the Handoff group when the last `Phase:` line is `finish — complete`.
3. Skip, or Select without the handoff, writes nothing.
4. Never write the line without explicit approval.
