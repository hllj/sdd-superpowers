---
name: session-wrap
description: Use when ending a session to capture memory candidates and narrative lessons before context is lost
---

# Session Wrap

**Announce at start:** "Starting session-wrap to capture session memory and lessons."

## Overview

<examples>
<example>
<context>The user says "let's wrap up" at the end of a session with several approach corrections and a couple of external references mentioned along the way.</context>
<correct>Invoke session-wrap, scan for feedback/project/user/reference memory candidates and lesson candidates, present a labeled digest, and write only the candidates the user approves.</correct>
<incorrect>Silently write observations to memory without presenting them for approval, or let the session close without checking whether anything is worth capturing.</incorrect>
</example>
</examples>

Scan the conversation for knowledge worth preserving. Present candidates for approval. Write only what the user approves — skipped candidates produce no files.

## Quick Mode (auto-digest)

**When invoked by an endpoint skill (e.g., `finishing-a-development-branch`) or routed via `sdd-workflow`.** Scan the conversation and this session's `Ruling:`/`BLOCKED:`/`Fix:`/`Finding:` lines (memory and lesson candidate sources); produce a digest of up to 5 candidates labeled by type:

```
**Memory candidates:**
- [feedback] <summary>

**Lesson candidates:**
- [lesson] <summary>

**Handoff:**
- [handoff] Handoff: <phase|none> — done: <…> — next: <…> — open: <…|none>

Save these?
1. **Save all** — write all to standard locations; report "N memories written, M lessons written"; suggest commit
2. **Select** — name bullets to keep; write only those
3. **Skip** — save nothing
4. **Deep Mode** — hand off to Deep Mode below
```

**Handoff group (both modes):** Draft from those same lines (`git diff HEAD -- <progress.md>` plus this session's commits). Suppress the group when the spec's last `Phase:` line is `finish — complete`. Save all, or Select naming the handoff, appends exactly that line; Skip, or Select without it, writes nothing. Close with `handoff written` or `handoff skipped`. Template: `reference.md` `### Progress lines`.

**Select with no bullets named:** Treat as Skip — write nothing.
**No candidates:** Report "Nothing worth saving found this session." Close without prompting.
**Over 5:** Present top 5; note more are available in deep mode.
**On write:** Memory → `.claude/memory/<slug>.md` + `MEMORY.md`. Lessons → `docs/lessons/YYYY-MM-DD-<slug>.md` (create if needed). On memory slug collision, warn before overwriting. Suggest `chore(memory): capture session learnings`.

## Deep Mode (full review)

**When invoked directly by the user, or when the user selects "Deep Mode".** Review each candidate individually. Memory phase, lesson phase, and closing summary: see `reference.md`. Write only approved ones.

## Constraints

- Does NOT spawn subagents — runs entirely in-session
- Does NOT write any file the user has not approved or re-propose skipped candidates
- Quick Mode does NOT auto-write files — the user must explicitly choose "Save all" or "Select"

## Error Handling

- **Memory slug collision**: Warn before overwriting; ask whether to overwrite, rename, or skip.
- **No candidates**: Report "Nothing worth saving found this session" and close.
- **User requests gate bypass**: No memory, lesson, or handoff write without explicit approval. Offer "Save all" as the faster path. More in `reference.md`.
