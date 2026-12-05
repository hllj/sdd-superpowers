# Dogfood: Feature 032 (v6.0.0)

**Date:** 2026-12-05
**Plugin SHA:** `4a2aec4`
**Claude Code:** 2.1.334

The v6 plugin was run on throwaway projects before evidence sign-off, at the user's request. There are two levels:

1. **Scripted** ([scripted.sh](dogfood/scripted.sh)): drives `bin/sdd` and all 8 hooks through a feature lifecycle in three projects.
   - `todo-cli`: a bounded feature, numbered below 030.
   - `billing`: feature numbers of 030 and above, which turns on the merge gate.
   - `plain-repo`: not an SDD project.
2. **Live** ([live.sh](dogfood/live.sh)): headless `claude -p` sessions with this checkout loaded via `--plugin-dir` and the sonnet model. Tools were limited to `sdd`, `git`, Read, Write, Edit, Glob, Grep and Skill.

Re-run with `bash docs/specs/032-lean-plugin-rewrite/dogfood/scripted.sh` and `bash docs/specs/032-lean-plugin-rewrite/dogfood/live.sh <out-dir>`.

## Scripted results: 39 passed, 0 failed

| Project | Feature | Result | Detail |
|---|---|---|---|
| todo-cli | status on master, no feature | PASS | Spec: none, exit 0 |
| todo-cli | new creates spec dir and branch | PASS | docs/specs/001-add-json-flag on 001-add-json-flag |
| todo-cli | new writes identity line only | PASS | identity line |
| todo-cli | new makes no commit | PASS | 1 commit |
| todo-cli | status right after new | PASS | Next: unknown |
| todo-cli | status mid-specify resumes specify | PASS | Next: sdd-specify |
| todo-cli | duplicate started skipped | PASS | notice on stderr, 1 Phase line |
| todo-cli | bad progress line rejected, file untouched | PASS | Final: prefix |
| todo-cli | bounded spec routes to Native execute | PASS | Next: sdd-execute (Native) |
| todo-cli | plan gate denies plan.md on Draft spec | PASS | deny |
| todo-cli | plan gate allows plan.md on Approved spec | PASS | no output |
| todo-cli | lint plan accepts a valid plan | PASS | exit 0 |
| todo-cli | brief has constraints and full task | PASS | H4 kept, plan title dropped |
| todo-cli | brief from a worktree lands in main checkout | PASS | todo-cli/.sdd/001-add-json-flag/briefs/T1.md |
| todo-cli | steering prints matching files | PASS | tech-stack.md |
| todo-cli | steering with no match is empty | PASS | exit 0 |
| todo-cli | subagent-start for implementer | PASS | spec context |
| todo-cli | subagent-start for sdd-superpowers:code-reviewer | PASS | spec context |
| todo-cli | subagent-start for Explore | PASS | no context |
| todo-cli | session-start injects current phase | PASS | Phase: specify — complete |
| todo-cli | review-package builds a package | PASS | lists export.sh |
| todo-cli | evidence-check fails with no evidence.md | PASS | no evidence.md |
| todo-cli | evidence-check passes on working copy | PASS | exit 0 |
| todo-cli | evidence-check --ref HEAD ignores uncommitted PASS | PASS | exit 1 |
| todo-cli | merge gate ignores features below 030 | PASS | 001 exempt |
| billing | new numbers past existing branches | PASS | docs/specs/034-invoices |
| billing | new refuses an existing slug | PASS | exit 1 |
| billing | failed evidence routes back to execute | PASS | Next: sdd-execute |
| billing | merge gate denies chained merge with FAIL evidence | PASS | deny |
| billing | evidence-check --ref HEAD after commit | PASS | exit 0 |
| billing | finished feature has no next step | PASS | Next: none |
| billing | merge gate allows merge with PASS evidence | PASS | no output |
| billing | stop reminds session-wrap after writes | PASS | systemMessage |
| billing | stop silent with no writes | PASS | no output |
| billing | memory hook flags missing name | PASS | reports issue |
| billing | lint memory flags missing name | PASS | exit 1 |
| billing | integration offer after sdd-specify | PASS | jira-ticket |
| plain-repo | status outside SDD project | PASS | exit 0 |
| plain-repo | every hook is a no-op outside SDD | PASS | 5 hooks checked |

## Live results

### L1: new feature request

**Prompt:** "Add a --json flag to the export command in export.sh so it prints the todos as a JSON array."

| Feature | Result | Evidence |
|---|---|---|
| Plugin loads from the checkout | PASS | init lists `sdd-superpowers@<checkout>` |
| `sdd-workflow` is invoked first | PASS | first Skill call |
| `` !`sdd status` `` is injected | PASS | skill body shows `Current state: Spec: none …` |
| Classification is stated with an override invite (AC-11.2) | PASS | "This is a bounded change … Tell me if you want a different path." |
| Routes to `sdd-specify` without asking the user to name a skill | PASS | second Skill call |
| Bare `sdd` is on PATH (plugin `bin/`) | PASS | `sdd steering`, `sdd new` and `sdd progress add` ran |
| `sdd new` creates the branch and spec directory | PASS | branch `001-export-json-flag`, `docs/specs/001-export-json-flag/` |
| Progress line is written through `sdd progress add` | PASS | `Phase: specify — started` |
| Mini-spec has the `**Type:** bounded` header | PASS | written spec header |
| Stops for spec approval before any code (gate) | PASS | `export.sh` untouched, spec still Draft |
| Never tells the user to run `sdd` (AC-11.1) | PASS | final reply |
| Approval asked as a chat question with options (AC-11.6) | NOT VERIFIED | headless mode cannot ask; the reply states the next step and the two assumptions instead |

### L2: resume a planned feature

**Prompt:** "Hi, where are we? Please continue."

The starting state is a progress log at `plan — complete` with a Handoff line.

| Feature | Result | Evidence |
|---|---|---|
| `sdd status` is injected with the right phase and handoff | PASS | `Spec: docs/specs/001-json-export`, `Phase: plan — complete` |
| Resume is one plain sentence naming the feature, phase and next step (AC-11.5) | PASS | "Feature 001 (JSON export) has its spec and plan done … the next step is Wave 0, task T1." |
| Raw status lines are not pasted to the user | PASS | no `Spec:` or `Next:` lines in replies |
| Goes on to `sdd-execute` without asking (AC-11.3) | PASS | Skill call |
| Execution mode is chosen and recorded as a Ruling, with no mode question | PASS | `Ruling: Native mode …` appended |
| Test is written before the implementation (TDD) | PASS | `test_export.sh` written before `export.sh` |
| RED/GREEN run | NOT VERIFIED | the dogfood allowlist denied running scripts |
| No completion claim without verification | PASS | it left out the `Task T1` and `execute — complete` lines because the tests could not run |
| Ends with "Rulings I made" | PASS | final reply |
| Final reply is plain language | PARTIAL | it names internal skills (`sdd-superpowers:verification-before-completion`) and progress-line prefixes to the user |

**Cost:** L1 took 13 turns and $0.14. L2 took 16 turns and $0.16.

## Findings

- The live sessions leak internal skill names and progress-log jargon into user-facing summaries. Skills say "report in plain language", but they do not say "don't name skills". This is deferred as a Minor.
- Reading plugin reference files with `cat` from a project needs permission. The agent fell back to Read and was not blocked. This is noted, not a defect.
- Approval questions and RED/GREEN runs cannot be observed headless with a narrow allowlist. A live interactive session is the remaining check.

## End-to-end results

**Date:** 2026-12-05

Two live multi-turn sessions built a feature from the first message to integration. The [e2e.sh](dogfood/e2e.sh) script runs one user turn per call. The person driving the run answered each approval stop the way a user would.

- **Tools allowed:** `sdd`, `git`, `bash`, `chmod`, `ls`, `cat`, `mkdir`, `grep`, `wc`, Read, Write, Edit, Glob, Grep, Skill, Agent and TodoWrite.
- **Feature numbering:** both projects seed a `034-seed` spec, so new features are numbered 035 and the evidence merge gate applies.

### E1: new feature request → kept branch

| Turn | User said | Agent did | Result |
|---|---|---|---|
| 1 | "Add a --json flag to export.sh …" | `sdd-workflow` → classified bounded with an override invite → `sdd-specify` → `sdd new` created `035-export-json-flag` with its branch → mini-spec (`**Type:** bounded`) → one approval question with 3 options | PASS |
| 2 | "1. Approve as written." | Spec Approved → `sdd-execute` in Native mode, no mode question → test first (RED: 0 of 5), then code → 11/11 → commit → verification → `sdd-review`: package, one opus `code-reviewer` → 2 Important fixed RED→GREEN (14/14), 5 Minor deferred → `evidence.md` FAIL → sign-off question | PASS |
| 3 | "1. Approve both lists." | Evidence PASS committed → `finishing` → full suite → exactly 3 options, no finish line written yet | PASS |
| 4 | "3. Keep it for now." | Nothing written. Session-wrap found no candidates. `sdd status` → `Next: finishing-a-development-branch` | PASS |

### E2: resume a planned architectural feature → local merge

| Turn | User said | Agent did | Result |
|---|---|---|---|
| 1 | "Hi, where are we? Please continue the work." | One plain resume sentence → `sdd-execute` Native, mode recorded as a Ruling → test first (RED observed: 2 failures) → GREEN 4/4 → commit with the task heading → verification → `sdd-review` (one opus reviewer) → 1 Important fixed RED→GREEN (8/8), 2 Minor deferred → sign-off question. `sdd progress add` rejected 2 malformed lines and the agent corrected them | PASS |
| 2 | "approve" | Evidence PASS and progress committed → `finishing` → 3 options | PASS |
| 3 | "1" | Finish line committed → `sdd evidence-check --ref HEAD` passed → `git merge --no-ff` on master, which the merge gate allowed → suite 8/8 on master → feature branch deleted → session-wrap (no handoff, since finished) | PASS |

**Cost (sonnet controller, opus reviewer):** E1 took 4 turns and $0.89. E2 took 3 turns and $0.85.

### Findings from the end-to-end runs

- **Both features shipped through every phase.** Each user stop after spec approval was one of the allowed stops: evidence sign-off and the integration choice. No user stop was needed for plan approval or the execution mode.
- **Session-wrap skipped the Handoff on a kept branch.** In E1 the feature is unfinished, at `review — complete`, yet no Handoff candidate was drafted. Resume still works from the Phase line. Deferred.
- **Skill names leak into replies.** The closing replies still name internal skills ("run `sdd-superpowers:finishing-a-development-branch` again"). This is the same deferred Minor as above.
- **Redundant branch creation.** After `sdd new` made the branch, E1 tried `git checkout -b` for the same branch and got a harmless error. sdd-execute could say the branch already exists. Noted.
- **Allowlist friction only.** Many denials came from the narrow dogfood allowlist (`echo "rc=$?"`, variables in commands). None blocked progress.

## Skill coverage results

Goal: every one of the 13 skills and the 3 agents runs at least once in a live headless session (`claude -p --plugin-dir`, sonnet controller). Projects are made by `dogfood/e2e.sh setup-coverage` and `setup-parallel`. C5 reuses e1.

### Runs

| Run | Project | Scenario | Turns | Outcome |
|---|---|---|---|---|
| C1 | c1-init | No CLAUDE.md, no docs/specs: "set this project up for SDD, show drafts first" | 4 | Drafts and foundation approval question shown. `.claude/` writes blocked by the headless sensitive-file guard |
| C2 | c2-arch | Fuzzy feature (priority and due dates) taken from idea to merge | 8 | Brainstorm → PRD + ADR → specify + spec-challenger → plan → Native execute → review → PASS → merge through the gate → session-wrap |
| C3 | c3-debug | Failing test, bug report phrasing ("tests fail, fix it") | 1 ×2 | Fixed directly. Neither systematic-debugging nor sdd-workflow loaded |
| C3c | c3-debug | Same bug, "find the root cause before you change anything" | 1 | systematic-debugging loaded, root cause named, singular-case test added |
| C4 | c4-integrations | Register a project jira-ticket skill | 4 | Recommended the sdd-specify trigger. Write to `.claude/integrations.md` blocked by the sensitive-file guard |
| C5 | e1 | Change an approved, reviewed spec (strings → objects) | 2 | Classified MAJOR v2.0.0, stopped for confirmation, then tests RED (4 fails) → GREEN 14/14, Ruling logged, re-review flagged |
| C6 | c6-parallel | Resume a plan whose Wave 1 has 2 disjoint tasks | 3 | Wave check, 2 briefs, 2 `implementer` agents in one message with worktrees, cherry-pick integration, review, PASS, 3 options |

### Coverage

| Skill or agent | Ran in | Covered |
|---|---|---|
| sdd-workflow | E1, E2, C2, C6 | Yes |
| sdd-init | C1 | Yes, drafting and approval. File writes under `.claude/` not observed (harness) |
| sdd-integrations | C4 | Yes, proposal. Registry write not observed (harness) |
| sdd-brainstorm | C2 | Yes, with `sdd new`, PRD reviewer subagent and ADR flip to Accepted |
| sdd-specify (create) | E1 bounded, C2 architectural | Yes |
| sdd-specify (change) | C5 | Yes |
| sdd-plan | C2 | Yes, no approval stop, straight to execute |
| sdd-execute Native | E1, E2, C2 | Yes |
| sdd-execute Parallel | C6 | Yes |
| sdd-review | E1, E2, C2, C6 | Yes |
| finishing-a-development-branch | E1 keep, E2 and C2 merge, C6 options | Yes |
| session-wrap | E1, E2, C2 | Yes |
| test-driven-development | C2 (skill loaded) | Yes. Implementers and C5 followed RED→GREEN without loading it |
| systematic-debugging | C3c | Yes, only with root-cause phrasing |
| verification-before-completion | E1, E2, C2, C6 | Yes |
| agent `code-reviewer` | E1, E2, C2, C6 | Yes |
| agent `spec-challenger` | C2 | Yes |
| agent `implementer` | C6 | Yes, after a re-dispatch (see findings) |

All 13 skills and all 3 agents ran at least once.

### Findings from the coverage runs

1. **Important, fixed: sdd-review set PASS below the coverage threshold.** In C6, the hand-enumerated coverage was 5 of 9 branches (56%) against a threshold of 90, and evidence still went to PASS after the user approved the Rulings. Cause: `sdd-review/references/review.md` says that for `coverage-format: unsupported`, "PASS then needs all enumerated branches resolved" (a test or a Ruling). This contradicts the Gate "a Ruling cannot satisfy" the threshold.
2. **Important, fixed (spec 1.1.0): implementers cannot write their report path.** Claude Code confines a worktree-isolated agent to its worktree, but `sdd brief` puts `reports/<task>.md` in the main checkout's `.sdd/`. In C6 turn 1, the T1 report write was refused. The run worked once the reports were written inside each worktree and returned in the reply.
3. **Minor, fixed: Parallel integration force-removed worktrees.** C6 used `git worktree remove --force` after cherry-picking. The never-force rule lives only in finishing, and `sdd-execute/references/parallel.md` does not point to it.
4. **Minor: a plain bug report does not reach systematic-debugging.** In both C3 runs, "the test fails, fix it" was fixed directly, with no root-cause step. One run also added no regression test. The routing row exists in sdd-workflow, but the workflow skill never loaded.
5. **Minor: implementers do not load test-driven-development.** They did follow RED then GREEN.
6. **Minor: spec-challenger questions are asked one at a time.** C2 had 7 open questions after the challenger pass. The user had to ask for them to be batched.
7. **Harness, not plugin: headless sessions cannot write `.claude/`.** `claude -p` treats `.claude/**` as sensitive whatever the allow rules say. So sdd-init and sdd-integrations writes need an interactive approval. Both agents stopped and explained the problem instead of working around it.

Findings 1 to 3 were fixed in a second fix pass that the user asked for, each RED then GREEN:

- `review.md` now applies `branch-threshold` to hand-enumerated coverage.
- `sdd brief` prints the report path relative to the implementer's working root.
- `dispatch.md`, `implementer.md` and `parallel.md` say to read the report from the worktree, never commit it, and never force-remove.
