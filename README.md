# SDD Superpowers

A Claude Code plugin for **Specification-Driven Development**: the spec is the source of truth, and code is built from it, test-first, with evidence before merge.

You work in plain chat. The agent runs the pipeline, asks only what it can't decide, and stops for you at three points: spec approval, evidence sign-off, and the merge choice.

The plugin was inspired by [superpowers](https://github.com/obra/superpowers).

## Quickstart

1. Add this repository as a marketplace and install the plugin (see [Install and update](#install-and-update)):

   ```bash
   claude plugin marketplace add hllj/sdd-superpowers
   claude plugin install sdd-superpowers@sdd-superpowers-local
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

## Install and update

This plugin is distributed from this GitHub repository only. It is no longer listed in Anthropic's plugin directory (delisted on 2026-12-05). The marketplace in this repository is named `sdd-superpowers-local`.

One command adds the marketplace and installs the plugin (needs a recent Claude Code; tested on 2.1.327):

```bash
claude plugin install sdd-superpowers --marketplace hllj/sdd-superpowers
```

Always name the source: do not rely on a bare `claude plugin install sdd-superpowers`. `hllj/sdd-superpowers` alone is a marketplace source, not a plugin name.

The same tasks step by step, in your shell:

| Task | Command |
|---|---|
| Add the marketplace | `claude plugin marketplace add hllj/sdd-superpowers` |
| Install | `claude plugin install sdd-superpowers@sdd-superpowers-local` |
| Check the installed version | `claude plugin list` |
| Update, step 1: refresh the marketplace | `claude plugin marketplace update sdd-superpowers-local` |
| Update, step 2: update the plugin | `claude plugin update sdd-superpowers@sdd-superpowers-local` |
| Uninstall | `claude plugin uninstall sdd-superpowers@sdd-superpowers-local` |

- Restart Claude Code after installing or updating.
- Auto-update is off by default for third-party marketplaces. Turn it on in `/plugin` under **Marketplaces**, or update by hand.
- Inside a session, `/plugin` opens the same actions as menus.
- In the desktop app's Code tab, use **+**, then **Add plugins**. Cloud sessions do not see plugins installed on your computer.
- To stay on one release, add the marketplace at a tag: `claude plugin marketplace add hllj/sdd-superpowers#v6.0.1`. Remove the marketplace first if you already added it.
- Without a GitHub SSH key, Claude Code clones over HTTPS. If it tries SSH and fails, set `CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1`.

### If you installed from Anthropic's plugin directory

The directory copy is the old 3.2.0. It no longer gets updates, and the directory may remove it. If `claude plugin list` shows `sdd-superpowers@anthropic-plugin-directory`, remove it first, so that two copies do not run their hooks side by side:

```bash
claude plugin uninstall sdd-superpowers@anthropic-plugin-directory
```

Then install from this repository:

```bash
claude plugin install sdd-superpowers --marketplace hllj/sdd-superpowers
```

Restart Claude Code, and check that `claude plugin list` shows one `sdd-superpowers` entry. If you installed with a `--scope` other than `user`, pass the same `--scope` to the uninstall command. If you added it through the desktop app or claude.ai, remove it there first.

Your project files (`docs/specs/`, `.claude/memory/`) stay where they are. Versions 4.0.0 and 5.0.0 changed the workflow a lot since 3.2.0; read [CHANGELOG.md](CHANGELOG.md) before you continue a feature.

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

PASS needs branch coverage at or above the project's threshold (default 90%), a test or Ruling for every uncovered branch, and your approval. It covers the commit named on the `**SHA:**` line of `evidence.md`: a later change outside the spec directory, `docs/lessons/` or `.claude/memory/` needs a new review.

The hooks find a feature's spec from its branch name: `NNN-slug`, `<type>/NNN-slug` or `<type>/TICKET-slug`. The merge hook is a guard for the agent, not branch protection: merges made in the web UI are not checked.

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
| `PreToolUse` Write or Edit `plan.md` | Blocks the plan unless `spec.md` is `Approved` |
| `PreToolUse` Write or Edit | Records that this session wrote files |
| `PostToolUse` Write memory file | Checks frontmatter and the `MEMORY.md` index entry |
| `PreToolUse` Bash `git merge`, `git pull`, `gh pr merge` | Blocks merging a feature without PASS evidence; `gh pr merge` needs the branch name, not a number or URL |
| `SubagentStart` | Gives the 3 SDD agents the active spec, phase and handoff |
| `Stop` | Once per session, after a turn with writes, reminds the agent to verify and, if the work is finished, run `session-wrap`; silent once `session-wrap` has run |

## Requirements

- Claude Code 2.1.91 or later: the first version that puts a plugin's `bin/` directory on the Bash tool PATH, which the plugin's agent tool needs.
- `git`, `bash` and `jq`.

## Releasing

Users receive a new release only when the version changes. A commit pushed without a version bump is not delivered to them.

1. Branch from `master`.
2. Set the new version, replacing `X.Y.Z`. Bump MINOR for a new skill, and MAJOR for a breaking hook or skill API change:

   ```bash
   scripts/bump-version.sh X.Y.Z
   ```

   It updates `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json` and the expected version in `tests/test_structure.sh`. `scripts/bump-version.sh --check` reports whether they agree.
3. Add a `CHANGELOG.md` section.
4. Validate and test:

   ```bash
   claude plugin validate .
   ```

   ```bash
   bash tests/hooks/run_all.sh
   ```

5. Try the working copy in a session before publishing. It replaces the installed copy for that session only:

   ```bash
   claude --plugin-dir .
   ```

6. Open a PR, wait for CI on Linux and macOS, then merge.
7. Tag the merged commit and publish the release, replacing `X.Y.Z`:

   ```bash
   git fetch origin
   git tag vX.Y.Z origin/master
   git push origin vX.Y.Z
   gh release create vX.Y.Z --verify-tag --title vX.Y.Z --notes "See CHANGELOG.md"
   ```

8. Check it as a user would: run the two update commands, then `claude plugin list`.

`claude plugin validate` currently warns that the plugin has no icon. An icon is not needed to install from this repository, but the warning makes `--strict` fail. `claude plugin tag` creates tags named `sdd-superpowers--vX.Y.Z`, which are needed only if another plugin declares a version dependency on this one; this project uses `vX.Y.Z`.

## Contributing

See [docs/contributing.md](docs/contributing.md).

## License

MIT
