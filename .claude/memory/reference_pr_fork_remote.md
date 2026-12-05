---
name: reference-pr-fork-remote
description: Push feature branches to origin (hllj/sdd-superpowers) and PR into master; there is no fork remote; the local plugin marketplace reads this folder, so check out master before updating the plugin
metadata:
  type: reference
---

As of 2026-12-05 this checkout has one remote, `origin` (`hllj/sdd-superpowers`). The earlier `fork` remote no longer exists.

**PRs:** push with `git push -u origin <branch>`, then `gh pr create --base master`. The desktop app can bind these PRs and read their CI.

**Plugin update on this machine:** the `sdd-superpowers-local` marketplace reads directly from this repo folder, so the installed version is whatever is checked out.

**How to apply:** check out `master` at the wanted commit first, then run:
1. `claude plugin marketplace update sdd-superpowers-local`
2. `claude plugin update sdd-superpowers@sdd-superpowers-local --scope local`
