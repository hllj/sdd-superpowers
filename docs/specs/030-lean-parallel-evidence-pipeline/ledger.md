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
