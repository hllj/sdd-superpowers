# Progress rules

Every phase skill appends to `docs/specs/NNN-slug/progress.md`, an append-only log. Write lines by running `sdd progress add "<line>"` as an agent step; never edit the file by hand.

1. `sdd progress add` validates the line against the grammar, rejects a bad line with a reason, and creates the file with its identity line when absent.
2. No duplicate `started`: when the last `Phase:` line is already `<phase> — started`, appending another is skipped. `sdd progress add` enforces this and exits 0.
3. Re-entry: when a phase is entered and the last `Phase:` line is not `<same phase> — started` (a later phase, a reopened spec, a failed review), append a fresh `started` line.
4. Appended lines are never rewritten or removed.

### Progress lines

- Phase started: `sdd progress add "Phase: <phase> — started — <date>"`
- Phase complete: `sdd progress add "Phase: <phase> — complete — <date>"`
- Review result: `sdd progress add "Phase: review — complete — <date> — evidence <PASS|FAIL>"`
- Decision: `sdd progress add "Ruling: <decision> — <why> — <cost if wrong>"`
- Handoff: `sdd progress add "Handoff: <phase> — done: <text> — next: <text> — open: <text>"`
