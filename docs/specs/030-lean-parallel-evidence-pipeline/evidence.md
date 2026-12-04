# Evidence: Lean Parallel Evidence Pipeline (030)

**Status:** PASS

PASS rule met (spec FR-7, `coverage-format: unsupported`): every enumerated changed branch resolved — 76 covered by tests, 10 by user-approved rulings; every AC met (AC-1.7 under spec v1.0.1); user approved the Rulings and Deferred Minors lists on 2026-12-04.

## Fresh Run

HEAD: `fa383938f2786fc31350648acf1f311df2c736c2` for the AC rows below (after the fix pass C1, C2, I1–I10).

Refresh by the controller at HEAD `d466e2e` (after spec v1.0.1 and the branch #73 test): `bash tests/hooks/run_all.sh` → `=== TOTAL: 13 files passed, 0 files failed ===` (test_review_package.sh 27/27); `bash tests/016-verify-skill-structure.sh` → `All 17 skills pass structural validation.`

| Command | Output excerpt |
|---------|----------------|
| `bash tests/hooks/run_all.sh` | `=== TOTAL: 13 files passed, 0 files failed ===` |
| `bash tests/hooks/test_pipeline_contracts.sh` | `Results: 97 passed, 0 failed` |
| `bash tests/hooks/test_pre_bash_merge_evidence_gate.sh` | `Results: 54 passed, 0 failed` |
| `bash tests/hooks/test_review_package.sh` | `Results: 25 passed, 0 failed` |
| `bash tests/hooks/test_lib.sh` | `Results: 14 passed, 0 failed` |
| `bash tests/hooks/test_skill_structure_016.sh` | `Results: 5 passed, 0 failed` |
| `bash tests/016-verify-skill-structure.sh` | `All 17 skills pass structural validation.` |
| `jq . hooks/hooks.json .claude-plugin/plugin.json .claude-plugin/marketplace.json` | exit 0, valid JSON |
| `git log --merges 52d0801..HEAD \| wc -l` | `0` (linear history, AC-2.9) |

Legend: PC = `bash tests/hooks/test_pipeline_contracts.sh`; GT = `bash tests/hooks/test_pre_bash_merge_evidence_gate.sh`; RP = `bash tests/hooks/test_review_package.sh`; S16 = `bash tests/hooks/test_skill_structure_016.sh`. Each excerpt is the PASS label line printed by that command.

## Acceptance Criteria

| AC | Test (file:line) | Command | Output excerpt | SHA |
|----|------------------|---------|----------------|-----|
| AC-1.1 | `tests/hooks/test_pipeline_contracts.sh:18-21` | PC | `PASS: AC-1.1: template has Goal` (and Spec:, Global Constraints, Review Focus) | `fa38393` |
| AC-1.2 | `tests/hooks/test_pipeline_contracts.sh:23` | PC | `PASS: AC-1.2: task block declares <field>` | `fa38393` |
| AC-1.3 | `tests/hooks/test_pipeline_contracts.sh:26` | PC | `PASS: AC-1.3: no fenced code outside Wave 0 in template` | `fa38393` |
| AC-1.4 | prose-only: `skills/sdd-plan/SKILL.md:58` | n/a (no test) | Review Focus entries each pinned by a named test case | `fa38393` |
| AC-1.5 | `tests/hooks/test_pipeline_contracts.sh:27-28` | PC | `PASS: AC-1.5: handoff offers Parallel` / `Native` | `fa38393` |
| AC-1.6 | `tests/hooks/test_pipeline_contracts.sh:30`, `tests/hooks/test_skill_structure_016.sh:13-14` | PC, S16 | `PASS: 016: fence outside Wave 0 fails the lint` | `fa38393` |
| AC-1.7 | measurement in `ledger.md` (AC-1.7 line); spec v1.0.1 | manual re-plan of spec 028 → `wc -w` | 2951 words vs original 6273 = 47% ≤ 50% target: **MET** ✓ | `1074e18` |
| AC-2.1 | `tests/hooks/test_pipeline_contracts.sh:35-36`; `skills/sdd-execute/reference.md:59` | PC | `PASS: AC-2.1: file-set disjointness check` / `earlier-wave interface check` | `fa38393` |
| AC-2.2 | prose-only: `skills/sdd-execute/reference.md:60` | n/a (no test) | failing check runs tasks sequentially + Ruling line | `fa38393` |
| AC-2.3 | `tests/hooks/test_pipeline_contracts.sh:34` | PC | `PASS: AC-2.3: worktree isolation per task` | `fa38393` |
| AC-2.4 | prose-only: `skills/sdd-execute/reference.md:61` | n/a (no test) | single-task wave runs in place, no worktree | `fa38393` |
| AC-2.5 | `tests/hooks/test_pipeline_contracts.sh:37-38` | PC | `PASS: AC-2.5: fast-forward integration` / `rebase onto feature branch` (cherry-pick variant ruled, see Rulings) | `fa38393` |
| AC-2.6 | `tests/hooks/test_pipeline_contracts.sh:39` | PC | `PASS: AC-2.6: green-between-integrations rule` | `fa38393` |
| AC-2.7 | prose-only: `skills/sdd-execute/reference.md:92` | n/a (no test) | wave end: every wave-owned test must pass | `fa38393` |
| AC-2.8 | `tests/hooks/test_pipeline_contracts.sh:40` | PC | `PASS: AC-2.8: escalation by dispatch-time override` | `fa38393` |
| AC-2.9 | prose-only: `skills/sdd-execute/reference.md:90`; runtime check | `git log --merges 52d0801..HEAD \| wc -l` | `0` | `fa38393` |
| AC-3.1 | `tests/hooks/test_pipeline_contracts.sh:74-76` | PC | `PASS: AC-3.1: implementer on sonnet` / `code-reviewer on opus` / `spec-challenger on opus` | `fa38393` |
| AC-3.2 | `tests/hooks/test_pipeline_contracts.sh:77` | PC | `PASS: AC-3.2: sdd-execute pins no model` | `fa38393` |
| AC-3.3 | `tests/hooks/test_pipeline_contracts.sh:78-79` | PC | `PASS: AC-3.3: sdd-brainstorm on opus` / `sdd-specify on opus` | `fa38393` |
| AC-3.4 | prose-only: `skills/sdd-review/SKILL.md:30`, `skills/subagent-driven-development/SKILL.md:19` | n/a (no test) | dispatches name `code-reviewer` (opus) / `implementer` | `fa38393` |
| AC-4.1 | `tests/hooks/test_pipeline_contracts.sh:41` | PC | `PASS: AC-4.1: Native mode documented` | `fa38393` |
| AC-4.2 | prose-only: `skills/sdd-execute/reference.md:107` | n/a (no test) | Native commits and ledger line per task | `fa38393` |
| AC-4.3 | prose-only: `skills/sdd-execute/SKILL.md:26,31` | n/a (no test) | both modes end in one sdd-review | `fa38393` |
| AC-4.4 | prose-only: `skills/sdd-execute/SKILL.md:38` | n/a (no test) | "Parallel mode only: never implement tasks directly" | `fa38393` |
| AC-5.1 | `tests/hooks/test_pipeline_contracts.sh:42` | PC | `PASS: AC-5.1: ledger file` | `fa38393` |
| AC-5.2 | `tests/hooks/test_pipeline_contracts.sh:44` | PC | `PASS: AC-5.2: completion line format` | `fa38393` |
| AC-5.3 | prose-only: `skills/sdd-execute/reference.md:51` | n/a (no test) | `Ruling: <decision> — <why> — <cost if wrong>` before acting | `fa38393` |
| AC-5.4 | `tests/hooks/test_pipeline_contracts.sh:43` | PC | `PASS: AC-5.4: final rulings list` | `fa38393` |
| AC-5.5 | prose-only: `skills/sdd-execute/SKILL.md:49` | n/a (no test) | four stop conditions listed | `fa38393` |
| AC-6.1 | `tests/hooks/test_review_package.sh:24-32` | RP | `PASS: AC-6.1: package contains diff` / `spec` / `Review Focus` / `ledger rulings` / `coverage output` | `fa38393` |
| AC-6.2 | `tests/hooks/test_review_package.sh:46-47` | RP | `PASS: AC-6.2: empty range rejected` / `no package written` | `fa38393` |
| AC-6.3 | `tests/hooks/test_review_package.sh:92` | RP | `PASS: AC-6.3: non-descendant range rejected` | `fa38393` |
| AC-6.4 | `tests/hooks/test_pipeline_contracts.sh:83-84` | PC | `PASS: AC-6.4: dispatches code-reviewer` | `fa38393` |
| AC-6.5 | `tests/hooks/test_pipeline_contracts.sh:85` | PC | `PASS: AC-6.5: declined-to-judge list` | `fa38393` |
| AC-6.6 | `tests/hooks/test_pipeline_contracts.sh:86` | PC | `PASS: AC-6.6: grade by reasonable user` | `fa38393` |
| AC-6.7 | `tests/hooks/test_pipeline_contracts.sh:87` | PC | `PASS: AC-6.7: fix pass proven by test` | `fa38393` |
| AC-6.8 | `tests/hooks/test_pipeline_contracts.sh:88` | PC | `PASS: AC-6.8: minors deferred` | `fa38393` |
| AC-6.9 | prose-only: `skills/sdd-review/reference.md:44` | n/a (no test) | undecided Critical/Important gets a Ruling | `fa38393` |
| AC-6.10 | `tests/hooks/test_pipeline_contracts.sh:62`; `skills/sdd-review/reference.md:45` | PC | `PASS: I6: no reviewer re-dispatch (AC-6.10)` | `fa38393` |
| AC-6.11 | prose-only: `skills/sdd-review/SKILL.md:3` | n/a (no test) | description covers direct user review requests | `fa38393` |
| AC-7.1 | `tests/hooks/test_pipeline_contracts.sh:92-94` | PC | `PASS: AC-7.1: evidence template exists` / `evidence has <section>` | `fa38393` |
| AC-7.2 | prose-only: `skills/sdd-review/reference.md:50` | n/a (no test) | re-run test and coverage commands after fix pass | `fa38393` |
| AC-7.3 | prose-only: `skills/sdd-review/reference.md:58` | n/a (no test) | PASS rule item 1; ruling cannot satisfy threshold | `fa38393` |
| AC-7.4 | prose-only: `skills/sdd-review/reference.md:59` | n/a (no test) | PASS rule item 2 | `fa38393` |
| AC-7.5 | `tests/hooks/test_pipeline_contracts.sh:96`; `skills/sdd-review/reference.md:60` | PC | `PASS: AC-7.5: evidence starts FAIL` | `fa38393` |
| AC-7.6 | `tests/hooks/test_pipeline_contracts.sh:97` | PC | `PASS: AC-7.6: unsupported fallback` | `fa38393` |
| AC-8.1 | `tests/hooks/test_pipeline_contracts.sh:101` | PC | `PASS: AC-8.1: steering declares <key>` | `fa38393` |
| AC-8.2 | prose-only: `skills/sdd-review/reference.md:58` | n/a (no test) | "default 90" | `fa38393` |
| AC-8.3 | `tests/hooks/test_pipeline_contracts.sh:102` | PC | `PASS: AC-8.3: sdd-init proposes <key>` | `fa38393` |
| AC-8.4 | `tests/hooks/test_pipeline_contracts.sh:104` | PC | `PASS: AC-8.4: sdd-init reports missing fields` | `fa38393` |
| AC-9.1 | `tests/hooks/test_pipeline_contracts.sh:109`; `skills/finishing-a-development-branch/SKILL.md:60` | PC | `PASS: AC-9.1: finishing checks evidence` | `fa38393` |
| AC-9.2 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:55-56` | GT | `PASS: AC-9.2: deny when evidence.md missing on source` | `fa38393` |
| AC-9.3 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:57` | GT | `PASS: AC-9.3: deny when Status FAIL on source` | `fa38393` |
| AC-9.4 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:59` | GT | `PASS: AC-9.4: allow when source evidence PASS (master dir has no evidence)` | `fa38393` |
| AC-9.5 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:61` | GT | `PASS: AC-9.5: unprefixed branch allowed` | `fa38393` |
| AC-9.6 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:62` | GT | `PASS: AC-9.6: spec <=029 allowed` | `fa38393` |
| AC-9.7 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:129` | GT | `PASS: AC-9.7: non-main HEAD allowed (RF-2 compound command)` | `fa38393` |
| AC-9.8 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:133` | GT | `PASS: AC-9.8: silent outside SDD project` | `fa38393` |
| AC-9.9 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:132` | GT | `PASS: AC-9.9: non-merge command allowed` | `fa38393` |
| AC-10.1 | `tests/hooks/test_pipeline_contracts.sh:113` | PC | `PASS: AC-10.1: workflow names <path> path` | `fa38393` |
| AC-10.2 | `tests/hooks/test_pipeline_contracts.sh:114` | PC | `PASS: AC-10.2: ambiguity takes heavier path` | `fa38393` |
| AC-10.3 | prose-only: `skills/sdd-workflow/SKILL.md:48` | n/a (no test) | "Paths upgrade mid-task (announce it) but never downgrade" | `fa38393` |
| AC-10.4 | prose-only: `skills/sdd-workflow/SKILL.md:43` | n/a (no test) | spike row: no committed changes | `fa38393` |
| AC-10.5 | `tests/hooks/test_pipeline_contracts.sh:115` | PC | `PASS: AC-10.5: bounded mini-spec` | `fa38393` |
| AC-10.6 | `tests/hooks/test_pipeline_contracts.sh:67-70`; `skills/sdd-workflow/SKILL.md:44` | PC | `PASS: I1: execute handles bounded mini-spec without plan.md` | `fa38393` |
| AC-11.1 | `tests/hooks/test_pipeline_contracts.sh:117` | PC | `PASS: AC-11.1: exploration before first question` | `fa38393` |
| AC-11.2 | prose-only: `skills/sdd-specify/reference.md:26` | n/a (no test) | first question about intent | `fa38393` |
| AC-11.3 | prose-only: `skills/sdd-specify/reference.md:27` | n/a (no test) | two lists: user said / assumed (invite-correction wording deferred, M10) | `fa38393` |
| AC-11.4 | `tests/hooks/test_pipeline_contracts.sh:116` | PC | `PASS: AC-11.4: specify dispatches spec-challenger` | `fa38393` |
| AC-11.5 | prose-only: `skills/sdd-specify/reference.md:116` | n/a (no test) | spec-challenger pass, one question per message | `fa38393` |
| AC-11.6 | prose-only: `skills/sdd-brainstorm/SKILL.md:43` | n/a (no test) | "Approval applies only to the artifact presented" | `fa38393` |
| AC-11.7 | `tests/hooks/test_pipeline_contracts.sh:118` | PC | `PASS: AC-11.7: contracts live in spec` | `fa38393` |
| AC-12.1 | `tests/hooks/test_pipeline_contracts.sh:122` | PC | `PASS: AC-12.1: <skill> removed` | `fa38393` |
| AC-12.2 | `tests/hooks/test_pipeline_contracts.sh:124-125` | PC | `PASS: AC-12.2: data-model template removed` / `contracts template removed` | `fa38393` |
| AC-12.3 | `tests/hooks/test_pipeline_contracts.sh:89-90` | PC | `PASS: AC-12.3: Mode A removed from SKILL.md` / `reference` | `fa38393` |
| AC-12.4 | `tests/hooks/test_pipeline_contracts.sh:127` | PC | `PASS: AC-12.4: no stale references` | `fa38393` |
| AC-12.5 | `tests/hooks/test_pipeline_contracts.sh:128-129` | PC; `jq .` | `PASS: AC-12.5: plugin.json 4.0.0` / `marketplace.json 4.0.0` | `fa38393` |
| AC-12.6 | `tests/hooks/test_pipeline_contracts.sh:131` | PC | `PASS: AC-12.6: <memory> notes feature 030` | `fa38393` |

## Diff Branch Coverage

- Coverage command: none; `coverage-format: unsupported` (steering `test-strategy.md`, Bash, no branch-coverage tool)
- Threshold: not applicable; all enumerated branches must be resolved (test or Ruling)
- Method: branches enumerated by hand over the diff `52d0801..HEAD` for every changed Bash file: the merge gate, the changed/added function in `detect-active-spec.sh` (`spec_dir_for_source`), `review-package.sh`, and the new check plus `SDD_PLAN_TEMPLATE` override in `tests/016-verify-skill-structure.sh`. Covering test = the case that drives the branch, verified by reading the test file.
- Result: **86 branches, 76 covered by tests, 10 resolved by user-approved rulings, 0 unresolved**

| # | Branch (file:line) | Description | Covering test (file:line) |
|---|--------------------|-------------|---------------------------|
| 1 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:6` | cwd absent, fall back to PWD | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:112` |
| 2 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:12` | not an SDD project, exit 0 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:133` |
| 3 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:26` | command lacks "merge", exit 0 pre-filter | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:132`, `:91` |
| 4 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:36` | flush emits a token (word present) | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54` |
| 5 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:36` | flush no-op (empty word, e.g. space after &&) | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:74` |
| 6 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:42` | quote closes | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:99` |
| 7 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:42` | char appended inside quote | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:73` |
| 8 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:46` | quote opens (single or double) | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:99` |
| 9 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:47` | backslash escape joins next char | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:94` |
| 10 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:48` | space or tab ends a word | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:96` |
| 11 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:51` | fd digit before > dropped (2>&1) | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:76` |
| 12 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:51` | fd digit before < dropped (operand of ||) | **UNCOVERED** (no `<` case) |
| 13 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:51` | redirect with non-digit word, no drop | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:74` |
| 14 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:55` | SEP appended | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:74` |
| 15 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:55` | SEP suppressed (leading or duplicate separator) | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:97`, `:74` |
| 16 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:56` | default arm: ordinary char appended | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54` |
| 17 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:59` | final flush after loop | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54` |
| 18 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:68` | no spec dir for source, return 0 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:61` |
| 19 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:73` | spec number all zeros, `n:-0` default | **UNCOVERED** (no `000-*` spec) |
| 20 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:74` | spec number below 30, return 0 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:62` |
| 21 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:74` | number at or above 30 or longer than 2 digits, gated | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:57`, `:63` |
| 22 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:77` | evidence line `**Status:** PASS`, allow | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:59`, `:60` |
| 23 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:80` | evidence missing or not PASS, deny | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54`, `:57`, `:58` |
| 24 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:76` | `git show` fails, `|| true` swallows | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54` |
| 25 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:89` | scan past non-git tokens to find git | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:86` |
| 26 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:90` | no git token in segment, return 0 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:108` |
| 27 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:93` | global-option loop entered | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:101` |
| 28 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:98` | `-C` with absolute path | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:82` |
| 29 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:98` | `-C` with relative path | **UNCOVERED** (all -C cases absolute) |
| 30 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:97` | `-C` dangling (no value) | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:105` |
| 31 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:100` | `-c`/`--git-dir`/`--work-tree`/`--namespace` skip value | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:101` |
| 32 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:101` | other global flag skipped | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:102` |
| 33 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:105` | subcommand is not merge, return 0 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:109` |
| 34 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:111` | positional token becomes a head | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54` |
| 35 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:113` | `--` makes the rest positional | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:104` |
| 36 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:117` | value-taking option skips its value (-m -X -s) | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:83`, `:85` |
| 37 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:116` | option without a value (--no-ff) | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:57` |
| 38 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:123` | no heads, return 0 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:106` |
| 39 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:126` | `rev-parse` fails, `|| true`, not main so return 0 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:118` |
| 40 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:127` | HEAD not main/master, return 0 | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:129` |
| 41 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:127` | HEAD is master or main, proceed | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54` (master), `:125` (main) |
| 42 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:129` | loop over more than one head | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:81` |
| 43 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:136` | SEP token closes a segment | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:74` |
| 44 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:137` | empty segment skipped | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:97` |
| 45 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:137` | non-empty segment checked | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54` |
| 46 | `scripts/hooks/pre-bash-merge-evidence-gate.sh:141` | non-SEP token appended to segment | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:54` |
| 47 | `scripts/hooks/lib/detect-active-spec.sh:57` | `${1:-${CWD:-$PWD}}` cwd default when arg absent | **UNCOVERED** (always called with cwd) |
| 48 | `scripts/hooks/lib/detect-active-spec.sh:63` | empty source ref, return 0 | **UNCOVERED** (gate never passes empty head) |
| 49 | `scripts/hooks/lib/detect-active-spec.sh:63` | ref starts with `-`, return 0 | `tests/hooks/test_lib.sh:63` |
| 50 | `scripts/hooks/lib/detect-active-spec.sh:64` | non-numeric ref name, return 0 | `tests/hooks/test_lib.sh:61` |
| 51 | `scripts/hooks/lib/detect-active-spec.sh:67` | ref unresolvable, return 0 | `tests/hooks/test_lib.sh:65` |
| 52 | `scripts/hooks/lib/detect-active-spec.sh:68` | empty sha (defensive, unreachable after rev-parse success) | **UNCOVERED** (unreachable) |
| 53 | `scripts/hooks/lib/detect-active-spec.sh:71` | tree entry matches, echo and return | `tests/hooks/test_lib.sh:57`, `:59` |
| 54 | `scripts/hooks/lib/detect-active-spec.sh:71` | tree entry does not match, loop continues | `tests/hooks/test_pre_bash_merge_evidence_gate.sh:64` |
| 55 | `scripts/hooks/lib/detect-active-spec.sh:76` | zero iterations or no match, fall through return 0 | `tests/hooks/test_lib.sh:68` |
| 56 | `scripts/hooks/lib/detect-active-spec.sh:75` | `ls-tree` fails, `|| true` (defensive; non-git exits at rev-parse) | **UNCOVERED** |
| 57 | `scripts/review-package.sh:14` | fewer than 3 args, usage exit 2 | `tests/hooks/test_review_package.sh:60` |
| 58 | `scripts/review-package.sh:14` | more than 4 args, usage exit 2 | **UNCOVERED** |
| 59 | `scripts/review-package.sh:19` | coverage-file arg absent, default empty | `tests/hooks/test_review_package.sh:40` |
| 60 | `scripts/review-package.sh:21` | base unresolvable, exit 2 | `tests/hooks/test_review_package.sh:62` |
| 61 | `scripts/review-package.sh:25` | head unresolvable, exit 2 | `tests/hooks/test_review_package.sh:64` |
| 62 | `scripts/review-package.sh:30` | base equals head (empty range), exit 2 | `tests/hooks/test_review_package.sh:45` |
| 63 | `scripts/review-package.sh:34` | base not ancestor of head, exit 2 | `tests/hooks/test_review_package.sh:91` |
| 64 | `scripts/review-package.sh:50` | ledger inside repo, exclude pathspec set | `tests/hooks/test_review_package.sh:23` |
| 65 | `scripts/review-package.sh:50` | spec dir outside repo (`../*`), no exclusion | `tests/hooks/test_review_package.sh:85` |
| 66 | `scripts/review-package.sh:50` | `realpath -m` fails, no exclusion | **UNCOVERED** (practically unreachable) |
| 67 | `scripts/review-package.sh:67` | spec.md present, cat | `tests/hooks/test_review_package.sh:23` |
| 68 | `scripts/review-package.sh:67` | spec.md absent, "not provided" | `tests/hooks/test_review_package.sh:69` |
| 69 | `scripts/review-package.sh:71` | plan.md present, cat | `tests/hooks/test_review_package.sh:23` |
| 70 | `scripts/review-package.sh:71` | plan.md absent, bounded note | `tests/hooks/test_review_package.sh:40` |
| 71 | `scripts/review-package.sh:75` | plan present, Review Focus extracted via awk | `tests/hooks/test_review_package.sh:23`, `:30` |
| 72 | `scripts/review-package.sh:78` | plan absent, bounded note in Review Focus | `tests/hooks/test_review_package.sh:40` (driven; assertion also matches Plan section, see M3) |
| 73 | `scripts/review-package.sh:76` | awk stops at the next `## ` heading | **UNCOVERED** (test plan ends at Review Focus) |
| 74 | `scripts/review-package.sh:83` | ledger present, rulings grepped | `tests/hooks/test_review_package.sh:23` |
| 75 | `scripts/review-package.sh:83` | ledger absent, no rulings | `tests/hooks/test_review_package.sh:70` |
| 76 | `scripts/review-package.sh:84` | ledger has no Ruling lines, `|| true` | `tests/hooks/test_review_package.sh:75` |
| 77 | `scripts/review-package.sh:89` | coverage file given and exists, cat | `tests/hooks/test_review_package.sh:23` |
| 78 | `scripts/review-package.sh:89` | coverage arg absent, "not provided" | `tests/hooks/test_review_package.sh:40` |
| 79 | `scripts/review-package.sh:89` | coverage arg given but file missing | **UNCOVERED** (M3 deferred) |
| 80 | `tests/016-verify-skill-structure.sh:76` | plan template exists, check runs | `tests/hooks/test_skill_structure_016.sh:21` |
| 81 | `tests/016-verify-skill-structure.sh:76` | plan template absent, check skipped | `tests/hooks/test_skill_structure_016.sh:17` |
| 82 | `tests/016-verify-skill-structure.sh:78` | fences outside Wave 0 greater than 0, FAIL and ERRORS+1 | `tests/hooks/test_skill_structure_016.sh:13` |
| 83 | `tests/016-verify-skill-structure.sh:78` | zero fences outside Wave 0, no failure | `tests/hooks/test_skill_structure_016.sh:21` |
| 84 | `tests/016-verify-skill-structure.sh:77` | awk: `## Wave 0` heading sets inw true | `tests/hooks/test_skill_structure_016.sh:21` |
| 85 | `tests/016-verify-skill-structure.sh:77` | awk: fence outside Wave 0 counted | `tests/hooks/test_skill_structure_016.sh:13` |
| 86 | `tests/016-verify-skill-structure.sh:77` | awk: fence inside Wave 0 not counted | `tests/hooks/test_skill_structure_016.sh:21` |

Totals: gate 46 branches (43 covered, 3 uncovered); `spec_dir_for_source` 10 (6 covered, 4 uncovered); `review-package.sh` 23 (19 covered, 4 uncovered); `tests/016` check 7 (7 covered, 0 uncovered). Overall 86 branches / 76 covered / 10 ruled (branch #73 gained a test at `tests/hooks/test_review_package.sh:94-95`, commit `d466e2e`).

## Uncovered Branches

Branch #73 is now covered by a test (`tests/hooks/test_review_package.sh:94-95`, RED with the awk stop broken, GREEN restored — commit `d466e2e`). The other 10 rulings were approved by the user on 2026-12-04 and are copied into ## Rulings.

| Branch (file:line) | Test or Ruling |
|--------------------|----------------|
| #12 `scripts/hooks/pre-bash-merge-evidence-gate.sh:51` | APPROVED `Ruling: the `<` operand shares the separator arm already tested for `;|&()`; no `<` case written — worst case an input-redirect token is not dropped, which cannot hide a merge head` |
| #19 `scripts/hooks/pre-bash-merge-evidence-gate.sh:73` | APPROVED `Ruling: a `000-*` spec number is below 30 and would be allowed anyway; no `000-` fixture — a bad default could mis-gate spec 000 only` |
| #29 `scripts/hooks/pre-bash-merge-evidence-gate.sh:98` | APPROVED `Ruling: relative `-C` joins to CWD, untested — a wrong join makes spec lookup fail and the merge is allowed (fail-open on an odd form)` |
| #47 `scripts/hooks/lib/detect-active-spec.sh:57` | APPROVED `Ruling: cwd default is a convenience never used by the gate (always passes cwd) — none if wrong today` |
| #48 `scripts/hooks/lib/detect-active-spec.sh:63` | APPROVED `Ruling: gate only calls it with non-empty heads (AC at gate :123) — an empty ref would return empty (allow)` |
| #52 `scripts/hooks/lib/detect-active-spec.sh:68` | APPROVED `Ruling: unreachable defensive check after a successful `rev-parse --verify` — none` |
| #56 `scripts/hooks/lib/detect-active-spec.sh:75` | APPROVED `Ruling: defensive `|| true`; non-git dirs exit earlier at rev-parse — none` |
| #58 `scripts/review-package.sh:14` | APPROVED `Ruling: more than 4 args is the same usage exit as fewer than 3 — wrong arg count produces a usage error either way` |
| #66 `scripts/review-package.sh:50` | APPROVED `Ruling: `realpath -m` does not fail on missing paths — if it did, the ledger would appear in the diff (noise only)` |
| #73 `scripts/review-package.sh:76` | COVERED — `tests/hooks/test_review_package.sh:94-95` ("review focus: extraction stops at next ## heading") |
| #79 `scripts/review-package.sh:89` | APPROVED `Ruling: missing coverage file prints "not provided" via the same else arm as an absent arg — duplicates M3 deferred minor` |

## Rulings

- Ruling: subagents read their task section from the committed plan.md instead of receiving it pasted — plan is committed at 86cba12 and Wave 0 code is ~300 lines; pasting would bloat controller context — cost if wrong: a subagent reads the wrong section (mitigated by naming the exact heading).
- Ruling: parallel waves under the pre-030 sdd-execute use Agent isolation "worktree" per task and rebase+ff integration, dogfooding ADR 030-parallel-wave-worktree-execution — the current skill only knows shared-tree parallel groups — cost if wrong: integration friction, fallback is sequential.
- Ruling: between Wave 0 and wave integration the suite is expected red only for test_pipeline_contracts / test_pre_bash_merge_evidence_gate / test_review_package assertions owned by not-yet-integrated tasks (AC-2.6 rule) — cost if wrong: a real regression hides among expected failures; mitigated by per-file comparison against baseline.
- Ruling: integrate single-commit task branches by cherry-pick instead of rebase+ff — task branches are checked out in their own worktrees so they cannot be rebased from the main tree; cherry-pick of one commit yields identical linear history — cost if wrong: none for 1-commit tasks; multi-commit tasks would need `git cherry-pick base..tip`.
- Ruling: integrated T1,T2,T4,T5 before T3 (plan order T1..T5) — T3 was BLOCKED on worktree base and re-dispatched; tasks are file-disjoint so order does not matter — cost if wrong: none.
- Ruling: accept T3 excluding <spec-dir>/ledger.md from the package diff — its Ruling: lines are already in ## Rulings and RF-3 requires each ruling once — cost if wrong: reviewer cannot see non-ruling ledger edits in the diff (it can still read ledger.md).
- Ruling: add Task T9b (trim finishing-a-development-branch 693w, sdd-brainstorm 831w, sdd-specify 724w, subagent-driven-development 593w SKILL.md files to ≤500 words, moving detail to reference.md) in Wave 3 alongside T9 — Global Constraints require ≤500 words and 016 only checks lines — cost if wrong: trimming drops guidance; mitigated by moving, not deleting, content.
- Ruling: T9b moved the "Announce at start" line of finishing/sdd-brainstorm/sdd-specify into reference.md — to fit 500 words — cost if wrong: skills stop announcing themselves; flagged to the final reviewer.
- Ruling: one fix pass for C1, C2, I1–I10 dispatched as ONE implementer (sonnet) in place on the feature branch (single-task wave, no worktree) — superpowers/ADR-030-d single fix wave — cost if wrong: a large fix diff with only TDD + suite as verification.

- Ruling: the `<` operand shares the separator arm already tested for `;|&()`; no `<` case written — worst case an input-redirect token is not dropped, which cannot hide a merge head (branch #12)
- Ruling: a `000-*` spec number is below 30 and would be allowed anyway; no `000-` fixture — a bad default could mis-gate spec 000 only (branch #19)
- Ruling: relative `-C` joins to CWD, untested — a wrong join makes spec lookup fail and the merge is allowed (fail-open on an odd form) (branch #29)
- Ruling: cwd default is a convenience never used by the gate (always passes cwd) — none if wrong today (branch #47)
- Ruling: gate only calls it with non-empty heads (AC at gate :123) — an empty ref would return empty (allow) (branch #48)
- Ruling: unreachable defensive check after a successful `rev-parse --verify` — none (branch #52)
- Ruling: defensive `|| true`; non-git dirs exit earlier at rev-parse — none (branch #56)
- Ruling: more than 4 args is the same usage exit as fewer than 3 — wrong arg count produces a usage error either way (branch #58)
- Ruling: `realpath -m` does not fail on missing paths — if it did, the ledger would appear in the diff (noise only) (branch #66)
- Ruling: missing coverage file prints "not provided" via the same else arm as an absent arg — duplicates M3 deferred minor (branch #79)
- Ruling: AC-1.7 target changed by spec PATCH v1.0.1 to ≤50% of the original plan — 028 has no spec.md so an absolute target was unreliable — cost if wrong: plans shrink less than hoped; measured 47%.

## Deferred Minors

- Final: minor (deferred): M1 hook false positive on `echo git merge …`
- Final: minor (deferred): M2 metachar tests prove less than labelled
- Final: minor (deferred): M3 review-package missing-coverage-file, working-tree reads, vacuous Review Focus assertion, AC-6.3 no-package assertion
- Final: minor (deferred): M4 duplicated Model Selection heading in subagent-driven-development/reference.md
- Final: minor (deferred): M5 announce lines at end of reference files
- Final: minor (deferred): M6 evidence template frontmatter copied into prose evidence.md
- Final: minor (deferred): M7 cherry-pick integration not reflected in spec/ADR (needs sdd-spec-update PATCH)
- Final: minor (deferred): M8 "run in place" should still be an implementer dispatch in Parallel mode
- Final: minor (deferred): M9 baseline/plan-missing halts not labelled as preconditions
- Final: minor (deferred): M10 front-end prose gaps (AC-11.1 not re-asked, AC-11.3 invite correction, Ruling cost field, declined-approval follow-up)
- Final: minor (deferred): M11 `30-foo` does not map to `030-*`
- Final: minor (deferred): M12 016 awk toggles on `## ` inside Wave 0 fences
- Final: minor (deferred): M13 sdd-workflow 480 words vs 200-word every-session rule (pre-existing)

## User Approval

Approved by the user on 2026-12-04: the Rulings list (ledger rulings plus the 10 branch rulings and the AC-1.7 PATCH) and the Deferred Minors list (M1–M13).
