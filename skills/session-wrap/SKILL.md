---
name: session-wrap
description: Use when ending a session to capture memory candidates and narrative lessons before context is lost
---

# Session Wrap

## Steps

1. Scan the conversation and this session's `Ruling:`, `BLOCKED:`, `Fix:` and `Finding:` progress lines (`git diff HEAD` on `progress.md`, plus this session's commits).
2. Draft up to 5 candidates, labeled memory (feedback, project, user, reference) or lesson. Drop what code or git history already tells a fresh session.
3. Draft one handoff line, unless the spec's last phase line is `finish — complete`.
4. Ask one chat question with options: Save all, Select, Skip, or Deep review.
5. Write only what the user approved:
   - memory into `.claude/memory/<slug>.md` plus its `MEMORY.md` entry
   - lessons into `docs/lessons/YYYY-MM-DD-<slug>.md` from [the template](templates/lesson.md)
   - the handoff via `sdd progress add <spec-dir> "<line>"`
6. Report "N memories, M lessons written", then `handoff written` or `handoff skipped`. Suggest the commit `chore(memory): capture session learnings`.

Nothing worth saving: say so and close without asking. Select naming nothing counts as Skip.

## Gates

- No memory, lesson or handoff write without the user's approval in this session; a skipped candidate is never re-proposed.
- A slug collision needs the user's choice: overwrite, rename or skip.
- Runs in-session; never spawn subagents.

## References

- [modes.md](references/modes.md): read for Deep review, the Handoff rules and the Progress lines template.
