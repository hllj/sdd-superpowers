---
name: reference-pr-fork-remote
description: PRs for this repo push the feature branch to the `fork` remote and target hllj/sdd-superpowers master; the desktop app cannot bind them
metadata:
  type: reference
---

This checkout has two remotes:
- `origin`: `hllj/sdd-superpowers`, the upstream. `master` tracks `origin/master`.
- `fork`: `hop-bui-renesas/sdd-superpowers`, the user's fork.

Feature branches 026, 027, 028, and 030 were each pushed to `fork` and opened as PRs from `hop-bui-renesas:<branch>` into `hllj/sdd-superpowers` `master`. Examples: #49–#51 and #62.

**Why:** the user's GitHub account works through the fork, and the upstream repo receives cross-fork PRs. The desktop app's `bind_pr` refuses these PRs ("not a repository this session works in"), so PR/CI status has to be read with `gh pr checks <n> --repo hllj/sdd-superpowers`.

**How to apply:** for "push and create PR":
1. Push with `git push -u fork <branch>`.
2. Create the PR with `gh pr create --repo hllj/sdd-superpowers --base master --head hop-bui-renesas:<branch>`.
3. Don't retry `bind_pr`. Read CI once with `gh` and don't poll.
