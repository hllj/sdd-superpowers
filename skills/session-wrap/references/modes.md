# Session Wrap Modes

## Quick mode

Default, and the mode endpoint skills invoke. Present one digest, grouped by label:

- Memory candidates: `[feedback|project|user|reference] <summary>`
- Lesson candidates: `[lesson] <summary>`
- Handoff: the drafted line below

Options: Save all (write everything, report counts), Select (user names the bullets to keep), Skip (write nothing), Deep review.

Over 5 candidates: show the top 5 and say more exist in Deep review.

## Deep review

Used when the user asks for it or picks it from the digest. Review each candidate singly, asking Approve, Edit or Skip.

1. Memory phase. Scan by type:

   | Type | Scan for |
   |------|----------|
   | `feedback` | approach corrections or validations the user gave |
   | `project` | status, goal or deadline changes |
   | `user` | new preferences or expertise observed |
   | `reference` | external resources, tools or docs met |

   Present type, slug, rationale and body (Why, How to apply). On approval write the file and add it to `MEMORY.md`.
2. Lesson phase. Look for decisions that needed non-obvious reasoning, approaches that failed first, surprises and constraints found, insights that change how future specs or plans are written. Present each in the lesson template; create `docs/lessons/` if absent.
3. Closing summary as in the skill's last step. No candidates in a phase: report "No memory candidates found" or "No lesson candidates found" and go on.

## Handoff

Sources for the drafted line: this session's `Ruling:`, `BLOCKED:`, `Fix:` and `Finding:` lines (`git diff HEAD` on `progress.md` shows what this session added) and this session's commits touching the spec directory. Lines committed before the session started are not candidates.

Rules:

1. Use `none` for the phase when no phase was active.
2. Offer the handoff in both modes; suppress it when the last `Phase:` line is `finish — complete`.
3. Save all, or Select naming the handoff, appends exactly that line. Skip, or Select without it, writes nothing.
4. Never write it without explicit approval.

### Progress lines

- `Handoff: <phase|none> — done: <…> — next: <…> — open: <…|none>`
