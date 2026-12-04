# SDD progress — spec: docs/specs/031-per-spec-progress-handoff/
Phase: brainstorm — started — 2026-12-04
Ruling: hard rename ledger.md → progress.md with no read fallback — user chose it; ledger.md shipped only in v4.0.0 with one instance — cost if wrong: in-flight ledgers in other projects stop being read
Phase: brainstorm — complete — 2026-12-04
Phase: specify — started — 2026-12-04
Ruling: accepted all 8 spec-challenger defaults (finish line on merge/PR only; no duplicate started; resume table; 2000-char progress budget; body grammars now; session lines via git diff; suppress when finished; re-entry writes started) — user chose them — cost if wrong: spec-update PATCH/MINOR later
Phase: specify — complete — 2026-12-04
Phase: plan — started — 2026-12-04
Phase: plan — complete — 2026-12-04
Phase: execute — started — 2026-12-04
Ruling: write all execution events to this progress.md in the 031 grammar, never a ledger.md — FR-7 bootstrap; current sdd-execute still names ledger.md — cost if wrong: none, file already in 031 format
Ruling: leave the pre-existing uncommitted MEMORY.md edit and deleted project_plugin_cache_new_agents.md out of every 031 commit — unrelated user work — cost if wrong: user must commit them separately
Ruling: run single-task Wave 0 as an implementer dispatch in place (no worktree) — Parallel-mode gate forbids controller implementation — cost if wrong: none
