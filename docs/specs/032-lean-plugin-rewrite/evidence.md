# Evidence: Lean Plugin Rewrite (v6.0.0)

**Status:** FAIL

Evidence SHA: `4944f91` (feature commits, the fix pass, and the second fix pass for the coverage-run findings). Earlier rows below were verified at `4a2aec4`. Suite: `bash tests/hooks/run_all.sh` → `=== TOTAL: 21 files passed, 0 files failed ===`. `bin/sdd lint skills` clean. `jq .` passes on `hooks/hooks.json`, `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`. shellcheck is not installed.

## Dogfood

[dogfood.md](dogfood.md) records 39/39 scripted checks on 3 throwaway projects, plus two live headless Claude Code sessions (a new feature and a resume). The chat-flow ACs AC-11.1, 11.2, 11.3 and 11.5 were observed live. End-to-end multi-turn runs E1 and E2 then built two features from request to kept branch and local merge. They confirmed AC-11.2, 11.3, 11.5 and 11.6 live, along with TDD RED→GREEN, the single review, the evidence gate and both integration paths.

Skill coverage runs C1–C6 then ran all 13 skills and all 3 agents at least once (dogfood.md, Skill coverage results). Two Important findings were fixed in a second fix pass: the hand-counted coverage threshold, and the worktree-relative report path (spec 1.1.0).

## Acceptance Criteria

Full AC → test matrix: the final review report (code-reviewer, package `0e172a9`), re-checked after the fix pass. S = `tests/test_structure.sh`, C = `tests/cli/`.

| AC | Test (file) | Command | Output excerpt | SHA |
|----|-------------|---------|----------------|-----|
| AC-1.1–1.6 | S (13 dirs, word limits, removed names, writing-skills); C/test_sdd_lint.sh | run_all | 21 files passed | `4a2aec4` |
| AC-1.7 | S Gates keyword cases; review Load-Bearing walk (none LOST); restatements fixed in 9d56559 | run_all + review | PASS | `4a2aec4` |
| AC-2.1–2.4 | S (Iron Law, test-pressure absent, visual-mockups, init templates) | run_all | PASS | `4a2aec4` |
| AC-2.5 | Ruling: agent behaviour, verified by reading sdd-init steps | — | — | `4a2aec4` |
| AC-3.1–3.7 | C/test_sdd_status.sh; S workflow injection; test_session_start.sh | run_all | PASS | `4a2aec4` |
| AC-4.1–4.9 | C/test_sdd_new.sh; S brainstorm/specify call sdd new | run_all | PASS | `4a2aec4` |
| AC-5.1–5.6 | C/test_sdd_progress.sh; S Progress lines templates (prefix asserted after I2) | run_all | PASS | `4a2aec4` |
| AC-5.7 | `bin/sdd lint progress docs/specs/032-lean-plugin-rewrite/progress.md` | lint | exit 0 | `4a2aec4` |
| AC-6.1–6.6 | C/test_sdd_brief.sh (H4 and fence cases after I3; relative report path after C6-2); S dispatch shape, agent pins, .gitignore, report stays in worktree | run_all | PASS | `4944f91` |
| AC-7.1–7.4, 7.6 | C/test_sdd_review_package.sh, test_sdd_evidence.sh (stderr after I4); test_pre_bash_merge_evidence_gate.sh; S agent pins | run_all | PASS | `4a2aec4` |
| AC-7.5, 7.7 | S sdd-review commits evidence.md (I5); finishing order check (I1); read in review | run_all | PASS | `4a2aec4` |
| AC-8.1–8.4 | C/test_sdd_steering.sh, test_sdd_lint.sh; test_post_write_memory_validate.sh | run_all | PASS | `4a2aec4` |
| AC-9.1–9.4 | S agent pins, hooks.json matcher; test_subagent_start.sh | run_all | PASS | `4a2aec4` |
| AC-10.1–10.9 | S hooks.json, removed files, versions, CHANGELOG, README, contributing; run_all layout | run_all + jq | PASS | `4a2aec4` |
| AC-10.10 | S no scripts/hooks/lib in rules/docs (I6); read in review | run_all | PASS | `4a2aec4` |
| AC-11.1, 11.4, 11.7 | S no user-run sdd, plan no approval wait, README chat flow | run_all | PASS | `4a2aec4` |
| AC-11.2, 11.3, 11.5, 11.6 | Ruling: agent behaviour, verified by reading the skills | — | — | `4a2aec4` |

## Diff Branch Coverage

- Coverage command: `unsupported` (steering `coverage-command: none`)
- Threshold: 90
- Result: hand enumeration by the reviewer over `bin/sdd`, `scripts/lib/*.sh` and `scripts/hooks/*.sh`. Every enumerated branch has a test after 4a2aec4, except the three in Uncovered Branches, which have a Ruling.

## Uncovered Branches

| Branch (file:line) | Test or Ruling |
|--------------------|----------------|
| `scripts/lib/brief.sh` main_root failure (plan outside a repo) | Ruling (rare path, exit-1 guard) |
| `scripts/lib/evidence.sh` absolute spec dir outside the repo prefix | Ruling (rare path, exit-1 guard) |
| `scripts/lib/new.sh` adopting a branch number that differs from the computed next | Ruling (rare path) |

## Rulings

- `Ruling: branch 032 stacked on 031-per-spec-progress-handoff (PR #64 still open) — 032 builds on progress.md and v5.0.0 — cost if wrong: rebase onto master after #64 merges`
- `Ruling: 13 skills, bin/sdd core 8, named agents with briefs, keep all 8 hooks, structural+CLI tests, single 6.0.0 release — user chose each in brainstorm — cost if wrong: spec-update or a follow-up feature`
- `Ruling: accepted all 10 spec-challenger defaults (Type header; NNN across dirs and branches; status branch-match only; keyed .sdd paths; anchored agent matcher; evidence-check --ref; allowed-tools for status; SessionStart unchanged; none vs unknown; sdd new ordering) — user chose them — cost if wrong: spec-update later`
- `Ruling: user stops after spec approval limited to evidence sign-off, merge choice, the 4 stop conditions and MAJOR spec changes; sdd commands are agent tools — user request after spec draft — cost if wrong: plan errors surface only at review`
- `Ruling: execute in Parallel mode without asking — plan has 6 then 8 file-disjoint tasks and the user asked for no mode question — cost if wrong: slower Native rerun of a wave`
- `Ruling: run single-task Wave 0 as an implementer dispatch in place (no worktree) — Parallel-mode gate forbids controller implementation — cost if wrong: none`
- `Ruling: accept T0 RF5 keyword swaps (sdd-plan NEEDS CLARIFICATION, session-wrap lesson) — substring collisions across Gates sections — cost if wrong: Wave 2 adjusts the commented table`
- `Ruling: stale scripts/hooks/lib mentions in .claude/rules and CLAUDE.md go to T13 and T14 — docs tasks own those files — cost if wrong: none`
- `Ruling: T10 also replaces the sdd-superpowers:using-git reference in agents/implementer.md with sdd-execute — using-git is removed in T11 and no Wave 2 task owns agents/ — cost if wrong: none`
- `Ruling: T7 adds the "- " prefix when post-write-memory-validate wraps lint_memory output — T5 prints bare issue lines and hook output must stay unchanged — cost if wrong: hook test catches it`
- `Ruling: one fix pass for I1–I6, Minor 3 restated rules (AC-1.7) and tests for the uncovered branches, as ONE implementer in place — single fix pass rule; Minor 3 breaks an AC — cost if wrong: larger fix diff verified by TDD and suite`
- `Ruling: leave uncovered brief main_root failure outside a repo, evidence absolute spec dir outside the repo, and sdd new adopting a branch number that differs from the computed one — rare paths with exit-1 guards and no user reach in the chat flow — cost if wrong: a confusing error message`
- `Ruling: AC-2.5, AC-11.2, AC-11.3, AC-11.5 and AC-11.6 are agent behaviour verified by reading the skills, not by an automated test — no eval suite in scope — cost if wrong: a chat-flow gap shows up in the first live session`
- `Ruling: second fix pass after evidence PASS for coverage findings C6-1 and C6-2 — the user asked to fix both now, overriding the one-fix-pass rule — cost if wrong: changes in brief.sh and four prose files land without a second opus review, covered by new tests`
- `Ruling: spec MINOR v1.1.0: report path relative to the implementer's working root — worktree-isolated agents cannot write the main checkout's .sdd/ — cost if wrong: controller reads reports from two roots (worktree vs in place)`

## Deferred Minors

- `Finding: spec_next_number counts any leading digits, so a 2026-hotfix branch yields 2027 — deferred`
- `Finding: evidence-check with a relative spec dir and --ref fails from a subdirectory — deferred`
- `Finding: sdd-specify create.md says sdd-execute commits the spec docs but no step does — deferred`
- `Finding: implementer step 1 says ask before starting instead of report NEEDS_CONTEXT — deferred`
- `Finding: finishing step 4 sends the user to sdd-review instead of invoking it — deferred`
- `Finding: sdd-review no-spec step contradicts review-package requiring a spec-dir — deferred`
- `Finding: lint_skills does not check References and lint_plan only finds column-0 fences — deferred`
- `Finding: sdd-init offers feat/NNN-slug branches that strict active-spec matching cannot resolve — deferred`
- `Finding: memory hook now reports a missing name field where v5 exited silently — deferred`
- `Finding: the 032 plan itself fails sdd lint plan because T0 has no Test cases field — deferred`
- `Finding: live sessions name internal skills and progress-line prefixes in user-facing summaries; skills say plain language but do not forbid skill names — deferred`
- `Finding: session-wrap drafted no Handoff for an unfinished kept branch in the E1 run — deferred`
- `Finding: a plain bug report does not reach systematic-debugging; fixes landed without a root-cause step — deferred`
- `Finding: implementers follow RED then GREEN without loading test-driven-development — deferred`
- `Finding: spec-challenger open questions are asked one at a time; 7 in the C2 run — deferred`

## User Approval

- Approved by: the user, in chat
- Date: 2026-12-05
- Lists approved: Rulings (13), Deferred Minors (12; re-approved after the end-to-end runs)
- Pending: re-approval of Rulings (15) and Deferred Minors (15) after the coverage runs and second fix pass
