---
date: 2026-12-04
spec: "031"
tags: [progress-log, dogfooding, grammar, hooks]
---

# Lesson: Hand-written progress lines break the grammar; check them at write time

## Context

Feature 031 introduced `progress.md` with a fixed line grammar. The controller wrote 031's own log by hand during execute and review.

## What happened

The controller wrote off-grammar lines twice:

1. Six `Task` lines with "(cherry-picked)" notes in place of `commits <sha>..<sha>`.
2. A `Finding:` line whose summary contained extra ` — ` separators.

The dogfood test ("grammar check passes 031 progress.md") caught both, but only at the next suite run. By then the lines were committed. Fixing them meant editing existing lines, which violates the append-only rule (FR-1). Both edits had to be recorded as Rulings or Findings.

## What to do next time

- Before committing any progress line, run `bash tests/hooks/test_progress_contracts.sh` (or the grammar check alone).
- Keep free-text fields free of ` — `. Use `;` inside a field instead.
- Add a write-time check, for example a PostToolUse hook on `docs/specs/*/progress.md` that validates appended lines. This is a candidate for 032.

## Signals to watch for

- A hand-written line with more than the expected number of ` — ` separators.
- Parenthetical notes inside a structured field.
- A dogfood grammar test that goes red right after the controller committed bookkeeping.
