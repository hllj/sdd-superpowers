# SDD ledger — plan: docs/specs/030-lean-parallel-evidence-pipeline/plan.md

Ruling: subagents read their task section from the committed plan.md instead of receiving it pasted — plan is committed at 86cba12 and Wave 0 code is ~300 lines; pasting would bloat controller context — cost if wrong: a subagent reads the wrong section (mitigated by naming the exact heading).
Ruling: parallel waves under the pre-030 sdd-execute use Agent isolation "worktree" per task and rebase+ff integration, dogfooding ADR 030-parallel-wave-worktree-execution — the current skill only knows shared-tree parallel groups — cost if wrong: integration friction, fallback is sequential.
Ruling: between Wave 0 and wave integration the suite is expected red only for test_pipeline_contracts / test_pre_bash_merge_evidence_gate / test_review_package assertions owned by not-yet-integrated tasks (AC-2.6 rule) — cost if wrong: a real regression hides among expected failures; mitigated by per-file comparison against baseline.
Task T0: complete (commits 86cba12..520b672, tests: 3 contract files RED as designed → pipeline 8/77, merge-gate 8/13, review-package 3/12)
Wave 1: check — files disjoint: yes (T1 sdd-plan+tests/016; T2 scripts/hooks+lib+hooks.json+test_lib; T3 scripts/review-package.sh; T4 agents/; T5 steering/test-strategy+sdd-init/reference); deps earlier-wave: yes (only Wave 0 tests)
Ruling: integrate single-commit task branches by cherry-pick instead of rebase+ff — task branches are checked out in their own worktrees so they cannot be rebased from the main tree; cherry-pick of one commit yields identical linear history — cost if wrong: none for 1-commit tasks; multi-commit tasks would need `git cherry-pick base..tip`.
Ruling: integrated T1,T2,T4,T5 before T3 (plan order T1..T5) — T3 was BLOCKED on worktree base and re-dispatched; tasks are file-disjoint so order does not matter — cost if wrong: none.
FINDING (feeds T6): Agent isolation "worktree" creates the worktree from master (default branch), not the feature-branch HEAD. 1 of 5 implementers was BLOCKED; others fast-forwarded/reset their empty branch to 520b672 (auto-mode classifier allowed it for some, denied for others). T6 must instruct implementers to align their empty worktree branch to the dispatched base SHA as step 1, and give the base SHA in the dispatch.
Task T1: complete (commits 520b672..f9a9ab4, tests: run_all + 016 → only owned-elsewhere contract assertions red; 016 all 20 pass)
Task T2: complete (commits f9a9ab4..7dbb9fb, tests: test_pre_bash_merge_evidence_gate 13/13, test_lib 10/10, hooks_json 16/16)
Task T4: complete (commits 7dbb9fb..4ae966f, tests: AC-3.1 x3 pass; no regression)
Task T5: complete (commits 4ae966f..b6f9a0d, tests: AC-8.x pass; memory_validate 12/12)
Ruling: accept T3 excluding <spec-dir>/ledger.md from the package diff — its Ruling: lines are already in ## Rulings and RF-3 requires each ruling once — cost if wrong: reviewer cannot see non-ruling ledger edits in the diff (it can still read ledger.md).
Task T3: complete (commits b6f9a0d..HEAD, tests: test_review_package 12/12; 5,000-line diff packaged in 0.019s < 10s)
Wave 1: complete — every test owned by Wave 1 green.
Wave 2: check — files disjoint: yes (T6 sdd-execute+subagent-driven-development+dispatching-parallel-agents; T7 sdd-review+finishing+receiving-code-review+requesting-code-review+team-practices; T8 sdd-workflow+sdd-brainstorm+sdd-specify); deps earlier-wave: yes (T4 agents, T3 script, T5 steering, T1 handoff)
Task T6: complete (commits ffeeeac..7c91d48, tests: AC-2.x/3.2/4.x/5.x 12/12; 016 pass)
Task T7: complete (commits 7c91d48..818e305, tests: AC-6.x/7.x/9.1/12.3 pass; memory_validate 12/12)
Task T8: complete (commits 818e305..d4b3cc7, tests: AC-3.3/10.x/11.x pass; 016 all 18 pass)
Wave 2: complete — every test owned by Wave 2 green; remaining 8 contract failures all owned by T9 (AC-12.1, 12.4, 12.5, 12.6).
Ruling: add Task T9b (trim finishing-a-development-branch 693w, sdd-brainstorm 831w, sdd-specify 724w, subagent-driven-development 593w SKILL.md files to ≤500 words, moving detail to reference.md) in Wave 3 alongside T9 — Global Constraints require ≤500 words and 016 only checks lines — cost if wrong: trimming drops guidance; mitigated by moving, not deleting, content.
Wave 3: check — files disjoint: yes (T9 sdd-tasks/README/CLAUDE.md/.claude/CLAUDE.md/docs/contributing.md/tests/016/manifests/CHANGELOG/memory; T9b the four SKILL.md + their reference.md); deps earlier-wave: yes
Task T9: complete (commits e9cca64..62df3b8, tests: contracts 77/77 after integration)
Task T9b: complete (commits 62df3b8..b9354d0, tests: 016 all 17 pass; four SKILL.md 496–499 words)
Wave 3: complete — run_all 12/12 files green, 016 green, jq ok, 0 merge commits since branch point.
Ruling: T9b moved the "Announce at start" line of finishing/sdd-brainstorm/sdd-specify into reference.md — to fit 500 words — cost if wrong: skills stop announcing themselves; flagged to the final reviewer.
AC-1.7 measurement: re-plan of spec 028 under new template = 2951 words (old 6273, −53%); 0 fenced lines outside Wave 0; all 8 derived FRs covered. Target <2000 → NOT MET. Note: 028 has no spec.md, FRs derived from design.md. Escalated to user (spec threshold vs template tightening) — not a ruling.
Final review (code-reviewer, opus, package sdd-review-package-b9354d0.md): NOT merge-ready — 2 Critical (C1 gate reads main working tree; C2 source-token parsing bypass incl. finishing's own `-m` form), 10 Important (I1 bounded path halts; I2 template Goal; I3 Wave 0 not a task; I4 implementer base alignment + dispatch contract; I5 routing.md stale; I6 receiving-code-review re-review; I7 missing coverage-command; I8 tasks.md leftovers; I9 review-package subdir pathspec; I10 uncovered branches incl. 016 FAIL path), 13 Minor.
Final: minor (deferred): M1 hook false positive on `echo git merge …`
Final: minor (deferred): M2 metachar tests prove less than labelled
Final: minor (deferred): M3 review-package missing-coverage-file, working-tree reads, vacuous Review Focus assertion, AC-6.3 no-package assertion
Final: minor (deferred): M4 duplicated Model Selection heading in subagent-driven-development/reference.md
Final: minor (deferred): M5 announce lines at end of reference files
Final: minor (deferred): M6 evidence template frontmatter copied into prose evidence.md
Final: minor (deferred): M7 cherry-pick integration not reflected in spec/ADR (needs sdd-spec-update PATCH)
Final: minor (deferred): M8 "run in place" should still be an implementer dispatch in Parallel mode
Final: minor (deferred): M9 baseline/plan-missing halts not labelled as preconditions
Final: minor (deferred): M10 front-end prose gaps (AC-11.1 not re-asked, AC-11.3 invite correction, Ruling cost field, declined-approval follow-up)
Final: minor (deferred): M11 `30-foo` does not map to `030-*`
Final: minor (deferred): M12 016 awk toggles on `## ` inside Wave 0 fences
Final: minor (deferred): M13 sdd-workflow 480 words vs 200-word every-session rule (pre-existing)
Ruling: one fix pass for C1, C2, I1–I10 dispatched as ONE implementer (sonnet) in place on the feature branch (single-task wave, no worktree) — superpowers/ADR-030-d single fix wave — cost if wrong: a large fix diff with only TDD + suite as verification.
Final: fixed C1+C2 — test_pre_bash_merge_evidence_gate.sh (evidence committed on source branch; bypass forms) RED→GREEN (24bd0c4)
Final: fixed I1 — contract "I1:" ×4 RED→GREEN (7fb71a8)
Final: fixed I2+I3+I4 — contract AC-1.1 Goal, I3, I4 RED→GREEN (26aea52)
Final: fixed I5+I6+I7 — contract I5/I6/I7 RED→GREEN (dc87c23)
Final: fixed I8 — AC-12.4 grep extended to tasks.md / "NO TASKS without" RED→GREEN (9c433c9)
Final: fixed I9 — test_review_package subdir case RED→GREEN (a585c9d)
Final: fixed I10 — test_skill_structure_016.sh + gate/lib/package branch cases RED→GREEN (fa38393)
Fix pass verification (controller, fresh): run_all 13/13 files green (contracts 97/97, gate 54/54, package 25/25, lib 14/14, 016-test 5/5); 016 all 17 skills; 0 merge commits.
Evidence: evidence.md written at fa38393 — Status FAIL (AC-1.7 not met; 11/86 changed branches uncovered with PROPOSED rulings; user approval pending).
Final: fixed branch #73 — test_review_package "extraction stops at next ## heading" RED→GREEN (d466e2e)
Ruling: AC-1.7 resolved by spec PATCH v1.0.1 (≤50% of original plan; measured 47%) — user-chosen — cost if wrong: plans shrink less than hoped.
User approval (2026-12-04): Rulings list incl. 10 branch rulings and Deferred Minors M1–M13 approved. evidence.md → Status PASS at d466e2e+1.
Phase: finish — complete — 2026-12-04
