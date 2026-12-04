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
Task T0: complete — commits 4476df3..d03ce81 — tests: run_all 8/15 files green; all red cases are new contracts owned by T1–T10; 016 17/17
Wave 1: check — files disjoint yes (T1 lib/progress.sh; T2 review-package.sh + 030 log; T3 execute/sdd/implementer; T4 review/receiving/finishing; T5 brainstorm/specify/plan/spec-update/workflow; T6 session-wrap); deps earlier-wave yes (Wave 0 only)
Task T1: complete — commits baf1689..2d5b8e1 — tests: test_progress_lib 43/43
Task T2: complete — commits 2d5b8e1..d61074c — tests: test_review_package 27/27; T2 contract cases green
Task T3: complete — commits d61074c..663f9af — tests: test_pipeline_contracts 97/97
Finding: T4 broke pre-existing AC-6.7/AC-6.8 assertions in test_pipeline_contracts.sh (old Final: wording) because Wave 0 did not update them — noted
Ruling: T4 also updates AC-6.7/AC-6.8 in test_pipeline_contracts.sh as a second commit — no other Wave 1 task modifies that file, so disjointness holds — cost if wrong: none
Task T4: complete — commits 663f9af..35b08d0 — tests: test_pipeline_contracts 97/97; T4 contract cases green
Task T5: complete — commits 35b08d0..4925dc0 — tests: T5 contract cases green; 016 17/17
Task T6: complete — commits 4925dc0..1902a27 — tests: session-wrap contract cases green; SKILL.md 495 words
Ruling: T4–T6 integrated in one batch with one suite run instead of a run after each — all six were file-disjoint and T1–T3 runs were green-between — cost if wrong: a regression is harder to attribute (none seen)
Ruling: add the brainstorm SKILL.md HARD-GATE one-line fix (allow progress.md as bookkeeping) to T10 — T5 flagged it and the file is in no task — cost if wrong: brainstorm gate text contradicts its reference
Wave 1: complete — every Wave 1-owned test green; remaining red owned by T7 T8 T9 T10 (session_start 10, subagent_start 6, stop 2, contracts 5)
Wave 2: check — files disjoint yes (T7 session-start.sh; T8 subagent-start.sh; T9 stop.sh; T10 README docs/contributing CLAUDE.md CHANGELOG manifests sdd-brainstorm/SKILL.md); deps earlier-wave yes (T1 lib integrated)
Finding: controller wrote 6 Task lines off-grammar (cherry-pick notes instead of <sha>..<sha>); the AC-1.4 dogfood check caught them; corrected in the same unpushed commit by amend — noted
Task T7: complete — commits 8af14b1..c9d5c0a — tests: test_session_start 22/22
Task T8: complete — commits c9d5c0a..37c7bc3 — tests: test_subagent_start 13/13
Task T9: complete — commits 37c7bc3..c035708 — tests: test_stop 19/19
Ruling: accept T10 updating the stale 030 AC-12.5 version assertion 4.0.0→5.0.0 in test_pipeline_contracts.sh — outside its file list but the 5.0.0 bump superseded it and no other task owns it — cost if wrong: none
Task T10: complete — commits c035708..87e7fda — tests: run_all 15/15 files; contracts 91/91; jq ok
Wave 2: complete — run_all 15/15 files green; 016 17/17; jq ok on 3 configs; shellcheck not installed
Finding: manual resume check on this repo shows Phase: execute and the tail in SessionStart, phase and handoff in SubagentStart — noted
Phase: execute — complete — 2026-12-04
Phase: review — started — 2026-12-04
Finding: final review (code-reviewer opus, package e76cad7): 0 Critical; 4 Important (I1 resume unreachable from sdd-workflow SKILL.md; I2 execute re-entry can skip started; I3 execute complete before final verification; I4 session-wrap does not mine progress lines for memory/lessons); 8 Minor; 5 uncovered branches; AC-6.3/6.4 untested — noted
Ruling: one fix pass for I1–I4 plus tests for the 5 uncovered branches and AC-6.3/6.4, dispatched as ONE implementer in place (single-task wave) — single fix pass rule; branch tests are cheap and avoid branch rulings — cost if wrong: larger fix diff verified only by TDD + suite
Fix: I1 — sdd-workflow SKILL.md routes to Resume from progress before classifying — RED→GREEN (4a9e0a8)
Fix: I2 — execute started rule uses the last Phase: line; routing re-entry covers any non-started last line — RED→GREEN (b29ee0e)
Fix: I3 — Phase: execute complete written only after verification-before-completion — RED→GREEN (e5c9fe5)
Fix: I4 — session-wrap mines Ruling/BLOCKED/Fix/Finding lines for memory and lesson candidates — RED→GREEN (5a8294a)
Fix: branches — tests for 5 uncovered lib branches plus AC-6.3/6.4 and the vacuous decision-01 assertion — tests added, no lib bug found (ca49c77)
Ruling: correct the off-grammar review Finding line (extra separators) in place — a permanently failing dogfood check is worse than one in-place edit of a controller line — cost if wrong: append-only violated a second time; recorded here
Finding: hand-written progress lines broke the grammar twice in this feature; a writer-side validator (or a PostToolUse check on progress.md) would catch it at write time — noted
Phase: review — complete — 2026-12-04 — evidence FAIL
Ruling: user approved the Rulings and Deferred Minors lists; evidence.md set to PASS — explicit approval in session — cost if wrong: none
Phase: review — complete — 2026-12-04 — evidence PASS
Phase: finish — complete — 2026-12-04
