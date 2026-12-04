# SDD progress — spec: docs/specs/032-lean-plugin-rewrite/
Phase: brainstorm — started — 2026-12-04
Ruling: branch 032 stacked on 031-per-spec-progress-handoff (PR #64 still open) — 032 builds on progress.md and v5.0.0 — cost if wrong: rebase onto master after #64 merges
Ruling: 13 skills, bin/sdd core 8, named agents with briefs, keep all 8 hooks, structural+CLI tests, single 6.0.0 release — user chose each in brainstorm — cost if wrong: spec-update or a follow-up feature
Phase: brainstorm — complete — 2026-12-04
Phase: specify — started — 2026-12-04
Ruling: accepted all 10 spec-challenger defaults (Type header; NNN across dirs and branches; status branch-match only; keyed .sdd paths; anchored agent matcher; evidence-check --ref; allowed-tools for status; SessionStart unchanged; none vs unknown; sdd new ordering) — user chose them — cost if wrong: spec-update later
Ruling: user stops after spec approval limited to evidence sign-off, merge choice, the 4 stop conditions and MAJOR spec changes; sdd commands are agent tools — user request after spec draft — cost if wrong: plan errors surface only at review
Phase: specify — complete — 2026-12-04
Phase: plan — started — 2026-12-04
Phase: plan — complete — 2026-12-04
Ruling: execute in Parallel mode without asking — plan has 6 then 8 file-disjoint tasks and the user asked for no mode question — cost if wrong: slower Native rerun of a wave
Phase: execute — started — 2026-12-04
Wave 0: check — files disjoint yes (single task T0); deps earlier-wave yes (none)
Ruling: run single-task Wave 0 as an implementer dispatch in place (no worktree) — Parallel-mode gate forbids controller implementation — cost if wrong: none
Task T0: complete — commits b585e41..8f4a312 — tests: run_all 10/21 files green; all red files are new contracts owned by T1–T14
Ruling: accept T0 RF5 keyword swaps (sdd-plan NEEDS CLARIFICATION, session-wrap lesson) — substring collisions across Gates sections — cost if wrong: Wave 2 adjusts the commented table
Ruling: stale scripts/hooks/lib mentions in .claude/rules and CLAUDE.md go to T13 and T14 — docs tasks own those files — cost if wrong: none
Wave 1: check — files disjoint yes (T1 progress-grammar.sh; T2 status.sh new.sh detect-active-spec.sh; T3 brief.sh steering.sh; T4 evidence.sh review-package-lib.sh review-package.sh; T5 lint.sh; T6 agents/*.md); deps earlier-wave yes (T0 only)
Task T1: complete — commits 8f4a312..859ec24 — tests: test_sdd_progress 27/27; run_all 11/21
Task T2: complete — commits 859ec24..010726a — tests: test_sdd_status 30/30, test_sdd_new 34/34; run_all 13/21
Task T3: complete — commits 010726a..34fddf4 — tests: test_sdd_brief 27/27, test_sdd_steering 18/18; run_all 15/21
Task T4: complete — commits 34fddf4..1f16d54 — tests: test_sdd_evidence 23/23, test_sdd_review_package 27/27; run_all 17/21
Task T5: complete — commits 1f16d54..15e17e3 — tests: test_sdd_lint green; run_all 18/21
Task T6: complete — commits 15e17e3..b4d7f01 — tests: agent frontmatter and reply contract cases green; run_all 18/21
Finding: sdd new on a branch already named NNN-slug reuses that number instead of treating the branch as a conflict, as test_sdd_new expects — noted
Ruling: T10 also replaces the sdd-superpowers:using-git reference in agents/implementer.md with sdd-execute — using-git is removed in T11 and no Wave 2 task owns agents/ — cost if wrong: none
Ruling: T7 adds the "- " prefix when post-write-memory-validate wraps lint_memory output — T5 prints bare issue lines and hook output must stay unchanged — cost if wrong: hook test catches it
Wave 1: complete — run_all 18/21; remaining red owned by Wave 2 (test_subagent_start T7, test_structure T7–T14, sdd lint skills T8–T13)
Wave 2: check — files disjoint yes (T7 scripts/hooks hooks.json shell-words.sh hook tests; T8 workflow init integrations; T9 brainstorm specify spec-update; T10 plan execute subagent-driven-development agents/implementer.md; T11 review finishing receiving-code-review using-git; T12 session-wrap tdd debugging verification; T13 writing-skills .claude/rules/skill-writing.md; T14 README CLAUDE.md contributing CHANGELOG manifests .gitignore); deps earlier-wave yes
Task T7: complete — commits b4d7f01..27fe1e0 — tests: hook tests green incl. subagent_start and merge gate; run_all 19/21
Task T8: complete — commits 27fe1e0..0dcf266 — tests: workflow init integrations lint clean; run_all 19/21
Task T9: complete — commits 0dcf266..2b19e44 — tests: brainstorm specify lint clean; run_all 19/21
Task T10: complete — commits 2b19e44..54e9d93 — tests: plan execute lint clean; run_all 19/21
Task T11: complete — commits 54e9d93..f7bbf5f — tests: review finishing lint clean; run_all 19/21
Task T12: complete — commits f7bbf5f..e2fd53e — tests: session-wrap and discipline lint clean; run_all 19/21
Task T13: complete — commits e2fd53e..a262562 — tests: writing-skills repo-local; run_all 20/21
Task T14: complete — commits a262562..67dea88 — tests: run_all 21/21; jq ok
Finding: sdd-init no longer generates .claude/rules files with subagents; the spec template list omits rules so this is in scope but changes init output — noted
Finding: implementers in worktrees could not see the untracked .sdd briefs until reading the main checkout by absolute path; T12 and T14 skipped writing report files — noted
Wave 2: complete — run_all 21/21 files green
Wave 3: complete — run_all 21/21; jq ok on 3 configs; sdd lint skills clean; 13 skills, 3121 SKILL.md words; progress lint clean; status and session-start show the phase; shellcheck not installed
Phase: execute — complete — 2026-12-05
Phase: review — started — 2026-12-05
Finding: final review (code-reviewer opus, package 0e172a9): 0 Critical; 6 Important (I1 finish line before choice and evidence; I2 workflow templates omit spec-dir; I3 brief stops at H4 and fences; I4 evidence reason on stdout; I5 evidence.md never committed before --ref check; I6 stale scripts/hooks/lib in .claude/rules); 11 Minor; uncovered branches listed — noted
Ruling: one fix pass for I1–I6, Minor 3 restated rules (AC-1.7) and tests for the uncovered branches, as ONE implementer in place — single fix pass rule; Minor 3 breaks an AC — cost if wrong: larger fix diff verified by TDD and suite
Fix: I1 — finishing asks the choice first; finish line and evidence-check only for merge or PR — RED→GREEN (c544a73)
Fix: I2 — progress templates use sdd progress add <spec-dir> plus the line; test asserts the prefix — RED→GREEN (2868e84)
Fix: I3 — brief task section ends only at ## or ### outside a code fence — RED→GREEN (97b256c)
Fix: I4 — evidence-check reason on stderr, stdout empty — RED→GREEN (4607806)
Fix: I5 — sdd-review commits evidence.md with the review progress lines — RED→GREEN (eb528d4, f7126bf)
Fix: I6 — .claude/rules point shared logic at scripts/lib/ — RED→GREEN (6bb6dd6)
Fix: M3 — restated rules replaced with pointers to their owner skills (AC-1.7) — RED→GREEN (9d56559)
Fix: branches — tests for uncovered branches in new, status, steering, progress_add, lint skills and memory, memory hook — tests added, no code bug found (4a2aec4)
Finding: spec_next_number counts any leading digits, so a 2026-hotfix branch yields 2027 — deferred
Finding: evidence-check with a relative spec dir and --ref fails from a subdirectory — deferred
Finding: sdd-specify create.md says sdd-execute commits the spec docs but no step does — deferred
Finding: implementer step 1 says ask before starting instead of report NEEDS_CONTEXT — deferred
Finding: finishing step 4 sends the user to sdd-review instead of invoking it — deferred
Finding: sdd-review no-spec step contradicts review-package requiring a spec-dir — deferred
Finding: lint_skills does not check References and lint_plan only finds column-0 fences — deferred
Finding: sdd-init offers feat/NNN-slug branches that strict active-spec matching cannot resolve — deferred
Finding: memory hook now reports a missing name field where v5 exited silently — deferred
Finding: the 032 plan itself fails sdd lint plan because T0 has no Test cases field — deferred
Ruling: leave uncovered brief main_root failure outside a repo, evidence absolute spec dir outside the repo, and sdd new adopting a branch number that differs from the computed one — rare paths with exit-1 guards and no user reach in the chat flow — cost if wrong: a confusing error message
Ruling: AC-2.5, AC-11.2, AC-11.3, AC-11.5 and AC-11.6 are agent behaviour verified by reading the skills, not by an automated test — no eval suite in scope — cost if wrong: a chat-flow gap shows up in the first live session
Finding: dogfood run (dogfood.md): scripted 39/39 pass on 3 throwaway projects; live headless L1 new feature and L2 resume behave as designed; approval question and RED/GREEN not observable headless — noted
Finding: live sessions name internal skills and progress-line prefixes in user-facing summaries; skills say plain language but do not forbid skill names — deferred
Ruling: user approved the Rulings and Deferred Minors lists after the dogfood run; evidence.md set to PASS — explicit approval in chat — cost if wrong: none
Phase: review — complete — 2026-12-05 — evidence PASS
Finding: end-to-end live runs E1 (new bounded feature, kept) and E2 (resume planned feature, merged) completed every phase with only the allowed user stops — noted
Finding: session-wrap drafted no Handoff for an unfinished kept branch in the E1 run — deferred
Finding: after sdd new created the branch, sdd-execute still tried git checkout -b for it (harmless error) — noted
Ruling: user re-approved the Deferred Minors list (now 12) after the end-to-end runs; evidence stays PASS — explicit approval in chat — cost if wrong: none
Ruling: second fix pass after evidence PASS for coverage findings C6-1 and C6-2 — the user asked to fix both now, overriding the one-fix-pass rule — cost if wrong: changes in brief.sh and four prose files land without a second opus review, covered by new tests
Fix: C6-1 — review.md unsupported coverage must meet branch-threshold — RED structure test failed, GREEN 67/67 and suite 21/21
Fix: C6-2 — brief prints worktree-relative report path; dispatch, implementer and parallel read it from the worktree, never commit it, never force-remove — RED brief and structure tests failed, GREEN suite 21/21
Finding: a plain bug report does not reach systematic-debugging; fixes landed without a root-cause step — deferred
Finding: implementers follow RED then GREEN without loading test-driven-development — deferred
Finding: spec-challenger open questions are asked one at a time; 7 in the C2 run — deferred
Ruling: spec MINOR v1.1.0: report path relative to the implementer's working root — worktree-isolated agents cannot write the main checkout's .sdd/ — cost if wrong: controller reads reports from two roots (worktree vs in place)
Ruling: user re-approved the Rulings (15) and Deferred Minors (15) lists after the coverage runs and second fix pass; evidence.md set to PASS — explicit approval in chat — cost if wrong: none
Phase: review — complete — 2026-12-05 — evidence PASS
Phase: finish — complete — 2026-12-05
Fix: memory-index — lint_memory and the memory hook accept an index entry linking the filename (<fname>) as well as the name slug — RED lint and hook tests failed, GREEN suite 21/21 and all 13 memories lint clean
Ruling: release 031 and 032 together as 5.0.0 instead of 5.0.0 then 6.0.0, and close PR #64 in favour of #66 — the user asked; 5.0.0 never shipped (upstream is 4.0.0) and #66 contains every 031 commit — cost if wrong: none; spec, plan and ADR keep their historical v6.0.0 wording
Ruling: drop the 030 cutoff so the merge evidence gate covers every numbered feature — the user asked; a new project starting at 001 was never gated by the hook — cost if wrong: merging an old pre-evidence feature branch now needs evidence.md
