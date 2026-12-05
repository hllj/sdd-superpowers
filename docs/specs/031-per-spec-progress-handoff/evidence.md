# Evidence: Per-Spec Progress Log and Session Handoff

**Status:** PASS

Fresh run at `ca49c77` (controller, after the fix pass): `bash tests/hooks/run_all.sh` → `=== TOTAL: 15 files passed, 0 files failed ===`; `bash tests/016-verify-skill-structure.sh` → `All 17 skills pass structural validation.`; `jq .` on hooks.json, plugin.json, marketplace.json → OK.

## Acceptance Criteria

| AC | Test (file: case) | Command | Output excerpt | SHA |
|----|-------------------|---------|----------------|-----|
| AC-1.1 | `test_progress_contracts.sh`: brainstorm/specify create identity line | run_all | PASS | ca49c77 |
| AC-1.2 | `test_pipeline_contracts.sh`: I1 execute creates progress with directory identity | run_all | PASS | ca49c77 |
| AC-1.3 | `test_progress_contracts.sh`: writer templates match grammar (9 writers) | run_all | PASS | ca49c77 |
| AC-1.4 | `test_progress_contracts.sh`: grammar check passes 031 progress.md; rejects bad fixture line | run_all | PASS | ca49c77 |
| AC-2.1 | `test_progress_contracts.sh`: rename: no whole-word ledger | run_all | PASS | ca49c77 |
| AC-2.2 | `test_progress_contracts.sh`: 030 progress.md exists, ledger.md absent, git log --follow reaches 0bf2c7b | run_all | PASS | ca49c77 |
| AC-2.3 | `test_progress_contracts.sh`: legacy first line, former lines unchanged, exactly one finish line appended | run_all | PASS | ca49c77 |
| AC-2.4 | `test_review_package.sh`: progress rulings listed; progress.md excluded from Diff and --stat | run_all | PASS | ca49c77 |
| AC-2.5 | `test_progress_contracts.sh`: versions 5.0.0; CHANGELOG BREAKING entry | run_all | PASS | ca49c77 |
| AC-3.1 | `test_progress_contracts.sh`: phase started/complete in each phase skill; I3 execute complete after verification | run_all | PASS | ca49c77 |
| AC-3.2 | `test_progress_contracts.sh`: no duplicate started rule; I2 last-Phase-line rule | run_all | PASS | ca49c77 |
| AC-3.3 | `test_progress_contracts.sh`: re-entry writes started; I2 routing re-entry | run_all | PASS | ca49c77 |
| AC-3.4 | `test_progress_contracts.sh`: review complete with evidence | run_all | PASS | ca49c77 |
| AC-3.5 | `test_progress_contracts.sh`: finishing appends finish only on merge/PR | run_all | PASS | ca49c77 |
| AC-3.6 | `test_progress_contracts.sh`: spec-update Ruling form, no Phase line | run_all | PASS | ca49c77 |
| AC-3.7 | `test_progress_contracts.sh`: Fix:/Finding: replace Final:; `test_pipeline_contracts.sh` AC-6.7/6.8 | run_all | PASS | ca49c77 |
| AC-3.8 | `test_progress_contracts.sh`: BLOCKED line on BLOCKED/NEEDS_CONTEXT | run_all | PASS | ca49c77 |
| AC-3.9 | `test_progress_contracts.sh`: implementer never writes progress.md | run_all | PASS | ca49c77 |
| AC-4.1 | `test_session_start.sh`: progress section present with phase and handoff | run_all | PASS | ca49c77 |
| AC-4.2 | `test_progress_lib.sh`: section budget keeps phase and handoff, drops oldest tail; over-budget phase+handoff | run_all | PASS | ca49c77 |
| AC-4.3 | `test_session_start.sh`: section order foundation, progress, MEMORY, spec | run_all | PASS | ca49c77 |
| AC-4.4 | `test_session_start.sh`: no progress.md → no progress section | run_all | PASS | ca49c77 |
| AC-4.5 | `test_session_start.sh`: stale handoff rendered stale; `test_progress_lib.sh` stale case | run_all | PASS | ca49c77 |
| AC-4.6 | `test_progress_contracts.sh`: workflow resume announcement and Resume Table; I1 SKILL.md routes to resume | run_all | PASS (prose) | ca49c77 |
| AC-4.7 | `test_progress_contracts.sh`: Resume Table finish row → none | run_all | PASS (prose) | ca49c77 |
| AC-5.1 | `test_subagent_start.sh`: spec and progress → title, objective, phase, handoff | run_all | PASS | ca49c77 |
| AC-5.2 | `test_subagent_start.sh`: progress without spec.md → phase and handoff | run_all | PASS | ca49c77 |
| AC-5.3 | `test_subagent_start.sh`: no spec, identity-only / no progress → no output | run_all | PASS | ca49c77 |
| AC-6.1 | `test_progress_contracts.sh`: session-wrap Handoff group | run_all | PASS (prose) | ca49c77 |
| AC-6.2 | `test_progress_contracts.sh`: finished suppression | run_all | PASS (prose) | ca49c77 |
| AC-6.3 | `test_progress_contracts.sh`: AC-6.3 Skip and Select-without-handoff write nothing | run_all | PASS (prose) | ca49c77 |
| AC-6.4 | `test_progress_contracts.sh`: AC-6.4 Save all and Select-naming-it append exactly that line | run_all | PASS (prose) | ca49c77 |
| AC-6.5 | `test_progress_contracts.sh`: I4 Quick Mode / Memory Phase / Lesson Phase mine progress lines | run_all | PASS (prose) | ca49c77 |
| AC-6.6 | `test_progress_contracts.sh`: handoff written / handoff skipped | run_all | PASS (prose) | ca49c77 |
| AC-6.7 | `test_progress_contracts.sh`: session-wrap SKILL.md ≤500 words (497) | run_all | PASS | ca49c77 |
| AC-7.1 | `test_stop.sh`: writes + unfinished progress → handoff reminder | run_all | PASS | ca49c77 |
| AC-7.2 | `test_stop.sh`: no progress / finished → message unchanged | run_all | PASS | ca49c77 |
| AC-7.3 | `test_stop.sh`: stop hook modifies nothing under docs/specs | run_all | PASS | ca49c77 |

## Diff Branch Coverage

- Coverage command: `unsupported` (steering: coverage-command none)
- Threshold: 90 — not measurable; every changed branch enumerated by hand by the reviewer (package e76cad7) and re-checked after the fix pass
- Result: all branches in `scripts/hooks/lib/progress.sh`, `session-start.sh`, `stop.sh`, `scripts/review-package.sh` covered; 2 branches resolved by ruling (below)

## Uncovered Branches

| Branch (file:line) | Test or Ruling |
|--------------------|----------------|
| `scripts/hooks/subagent-start.sh` — spec.md present, no progress.md → emits `Phase: none` / `Handoff: none` (exercised, output not asserted) | Ruling: accept unasserted; behaviour is deferred minor D2 |
| `scripts/hooks/session-start.sh` — SDD project with no spec directories → progress lookup skipped | Ruling: guarded by `[[ -n "$ACTIVE_SPEC_DIR" ]]`; same path as the pre-existing non-SDD test |

## Rulings

- Ruling: hard rename ledger.md → progress.md with no read fallback — user chose it; ledger.md shipped only in v4.0.0 with one instance — cost if wrong: in-flight ledgers in other projects stop being read
- Ruling: accepted all 8 spec-challenger defaults (finish line on merge/PR only; no duplicate started; resume table; 2000-char progress budget; body grammars now; session lines via git diff; suppress when finished; re-entry writes started) — user chose them — cost if wrong: spec-update PATCH/MINOR later
- Ruling: write all execution events to this progress.md in the 031 grammar, never a ledger.md — FR-7 bootstrap; current sdd-execute still names ledger.md — cost if wrong: none, file already in 031 format
- Ruling: leave the pre-existing uncommitted MEMORY.md edit and deleted project_plugin_cache_new_agents.md out of every 031 commit — unrelated user work — cost if wrong: user must commit them separately
- Ruling: run single-task Wave 0 as an implementer dispatch in place (no worktree) — Parallel-mode gate forbids controller implementation — cost if wrong: none
- Ruling: T4 also updates AC-6.7/AC-6.8 in test_pipeline_contracts.sh as a second commit — no other Wave 1 task modifies that file, so disjointness holds — cost if wrong: none
- Ruling: T4–T6 integrated in one batch with one suite run instead of a run after each — all six were file-disjoint and T1–T3 runs were green-between — cost if wrong: a regression is harder to attribute (none seen)
- Ruling: add the brainstorm SKILL.md HARD-GATE one-line fix (allow progress.md as bookkeeping) to T10 — T5 flagged it and the file is in no task — cost if wrong: brainstorm gate text contradicts its reference
- Ruling: accept T10 updating the stale 030 AC-12.5 version assertion 4.0.0→5.0.0 in test_pipeline_contracts.sh — outside its file list but the 5.0.0 bump superseded it and no other task owns it — cost if wrong: none
- Ruling: one fix pass for I1–I4 plus tests for the 5 uncovered branches and AC-6.3/6.4, dispatched as ONE implementer in place (single-task wave) — single fix pass rule; branch tests are cheap and avoid branch rulings — cost if wrong: larger fix diff verified only by TDD + suite
- Ruling: correct the off-grammar review Finding line (extra separators) in place — a permanently failing dogfood check is worse than one in-place edit of a controller line — cost if wrong: append-only violated a second time; recorded here
- Ruling: subagent-start.sh no-progress branch left unasserted — behaviour itself deferred as D2 — cost if wrong: a regression there is unnoticed
- Ruling: session-start.sh no-spec-dir branch left untested — single guarded condition, low risk — cost if wrong: hook emits an empty progress header

## Deferred Minors

- `Finding:` D1 — progress_section omits Phase:/Handoff: lines from the 15-line tail (shorter tail, earlier phases hidden); undocumented — deferred
- `Finding:` D2 — SubagentStart emits `Phase: none`/`Handoff: none` for specs with spec.md but no progress.md (inconsistent with SessionStart omitting the section) — deferred
- `Finding:` D6 — old `Task <N>: complete` wording remains in sdd-execute Step 4 and sdd-spec-update reference — deferred
- `Finding:` D7 — receiving-code-review maps "deferred or noted" to `— deferred` only — deferred
- `Finding:` M1 — phase+handoff longer than 2000 bytes exceed the section budget (whole-line rule wins; now tested, precedence undocumented) — deferred
- `Finding:` M2 — pre-existing 8000-byte `head -c` cap can split a multibyte char; relies on jq replacing invalid bytes — deferred
- `Finding:` M3 — grammar validator accepts `<…>` placeholders in real logs, trailing separators, impossible dates — deferred
- `Finding:` M5 — review-package.sh `grep -F 'Ruling:'` should anchor `^Ruling:` (pre-existing) — deferred
- `Finding:` M6 — sdd-execute/reference.md has an empty `### 2c` heading directly above `### Progress lines` — deferred
- `Finding:` M7 — controller amended its own progress lines twice (append-only violated; both recorded as Rulings/Findings) — deferred
- `Finding:` M8 — sdd-brainstorm/SKILL.md 502 words incl. frontmatter (body ≤500) — deferred
- `Finding:` M9 — skills/sdd-review/evidence-template.md Deferred Minors example still shows `Final: minor (deferred):` — deferred
- `Finding:` M10 — reviewer saw one unreproduced 14/15 suite run while a parallel git command ran (possible flaky test) — deferred

## User Approval

- Approved by: user (hop-bui-renesas), in session
- Date: 2026-12-04
- Lists approved: Rulings, Deferred Minors
