# SDD Superpowers

A Claude Code plugin for **Specification-Driven Development**: the spec is the source of truth, and code is built from it, test-first, with evidence before merge.

You work in plain chat. The agent runs the pipeline, asks only what it can't decide, and stops for you at three points: spec approval, evidence sign-off, and the merge choice.

The plugin was inspired by [superpowers](https://github.com/obra/superpowers).

## Quickstart

1. Install the plugin:

   ```bash
   /plugin install sdd-superpowers@superpowers-marketplace   # or: /plugin install sdd-superpowers
   ```

2. Open Claude Code in your project and set it up once:

   ```text
   You:   Set this project up for SDD.
   Agent: (asks about mission, stack and tests, then shows drafts)
          Do you approve the foundation?
   You:   Approve.
   ```

   This creates `.claude/memory/` (foundation, steering, index), `docs/specs/`, `docs/git-convention.md` and `.claude/CLAUDE.md`.

3. Ask for a feature in your own words:

   ```text
   You:   Add priorities and due dates to todos, and a list command that sorts by them.
   Agent: (brainstorms 2-3 approaches, writes prd.md and the spec, has spec-challenger attack it)
          Do you approve the spec?
   You:   Approve.
   Agent: (plans, builds test-first, runs one review, writes evidence.md)
          Do you approve the Rulings and Deferred Minors?
   You:   Approve both lists.
   Agent: 1. Merge locally  2. Push and create a PR  3. Keep the branch
   You:   2
   ```

4. Come back later in a new session and just ask:

   ```text
   You:   Where are we? Please continue.
   ```

   The agent reads `docs/specs/NNN-slug/progress.md` and resumes at the right phase.

Small tasks, like typos, config tweaks or questions, skip the pipeline.

## How it works

```mermaid
flowchart LR
    A[Request] --> W{sdd-workflow}
    W -->|fuzzy idea| B[sdd-brainstorm<br/>prd.md + ADRs]
    W -->|clear idea| S
    W -->|bug| D[systematic-debugging]
    W -->|resume| R[next phase from progress.md]
    B --> S[sdd-specify<br/>spec.md]
    S -->|user approves| P[sdd-plan<br/>plan.md in waves]
    P --> E[sdd-execute<br/>TDD, native or parallel]
    E --> V[sdd-review<br/>evidence.md]
    V -->|user signs off| F[finishing<br/>merge, PR or keep]
    F --> X[session-wrap]
```

**Bounded** changes get a one-page mini-spec and go straight to execute. **Architectural** changes get the full spec, a plan in waves, and parallel implementers.

### Parallel execution

```mermaid
sequenceDiagram
    participant C as Controller (your session)
    participant I1 as implementer T1
    participant I2 as implementer T2
    participant R as code-reviewer
    C->>C: wave check (files disjoint?)
    par one worktree each
        C->>I1: brief + base SHA
        C->>I2: brief + base SHA
    end
    I1-->>C: DONE, commit, report
    I2-->>C: DONE, commit, report
    C->>C: cherry-pick in plan order, full suite
    C->>R: review package
    R-->>C: findings, then one fix pass
```

## The hard gates

| Gate | Enforced by |
|---|---|
| No plan without an approved spec | `sdd-plan` and the plan-write hook |
| No code without a failing test first | `test-driven-development` |
| No completion claim without fresh verification | `verification-before-completion` |
| No merge without `evidence.md` reading `**Status:** PASS` | `finishing-a-development-branch` and the merge hook |

PASS needs branch coverage at or above the project's threshold (default 90%), a test or Ruling for every uncovered branch, and your approval. The merge gate applies to features numbered 030 or higher.

## Skills and agents

| Skill | Runs when |
|---|---|
| `sdd-workflow` | Any conversation in an SDD project: routes the work and resumes |
| `sdd-init` | A project has no `CLAUDE.md` and no `docs/specs/` |
| `sdd-integrations` | You connect your own skill (Jira, Confluence) to a phase |
| `sdd-brainstorm` | The idea is fuzzy or needs a technical decision |
| `sdd-specify` | A spec is written, or an approved spec changes |
| `sdd-plan` | A spec is approved |
| `sdd-execute` | A plan or mini-spec is ready |
| `sdd-review` | Implementation is complete |
| `finishing-a-development-branch` | Evidence is PASS |
| `session-wrap` | A session ends: memory, lessons, handoff |
| `test-driven-development` | Any implementation |
| `systematic-debugging` | A bug or unexpected behaviour |
| `verification-before-completion` | Before claiming work is done |

| Agent | Model | Role |
|---|---|---|
| `implementer` | sonnet | One plan task, test-first, in its own worktree |
| `spec-challenger` | opus | Read-only attack on a draft spec |
| `code-reviewer` | opus | The single final review against spec and plan |

## Project files

```mermaid
flowchart TB
    subgraph M[".claude/memory/"]
        F[foundation.md<br/>mission and principles<br/>loaded every session]
        ST[steering/*.md<br/>stack, tests, conventions<br/>loaded by the skills that need them]
        MI[MEMORY.md<br/>index of learned facts]
    end
    subgraph D["docs/specs/NNN-slug/"]
        PR[prd.md] --> SP[spec.md] --> PL[plan.md]
        PG[progress.md<br/>append-only log and handoff]
        EV[evidence.md<br/>review result]
    end
    M -.-> D
```

`.sdd/` holds per-task briefs and reports. It is git-ignored.

## Hooks

Hooks run automatically, so a gate can't be skipped by a distracted session or a subagent. They do nothing outside a project with `docs/specs/`.

| Event | What it does |
|---|---|
| `SessionStart` | Injects the foundation, memory index, active spec and its `progress.md` |
| `PreToolUse` Write `plan.md` | Blocks the plan unless `spec.md` is `Approved` |
| `PreToolUse` Write or Edit | Records that this session wrote files |
| `PostToolUse` Write memory file | Checks frontmatter and the `MEMORY.md` index entry |
| `PreToolUse` Bash `git merge` | Blocks merging a feature into main/master without PASS evidence |
| `SubagentStart` | Gives the 3 SDD agents the active spec, phase and handoff |
| `Stop` | After a session with writes, reminds the agent to verify and run `session-wrap` |

## Requirements

- Claude Code 2.1.91 or later: the first version that puts a plugin's `bin/` directory on the Bash tool PATH, which the plugin's agent tool needs.
- `git`, `bash` and `jq`.

## Contributing

See [docs/contributing.md](docs/contributing.md).

## License

MIT
