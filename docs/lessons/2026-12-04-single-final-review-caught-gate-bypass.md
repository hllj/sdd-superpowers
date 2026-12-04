---
date: 2026-12-04
spec: "030"
tags: [review, hooks, security, testing]
---

# Lesson: Single final review caught two critical gate flaws the wave tests missed

## Context

Feature 030 added `pre-bash-merge-evidence-gate.sh`. It blocks `git merge` of a feature branch into main/master unless that spec's `evidence.md` says `**Status:** PASS`. Wave 0 contract tests pinned the hook's behaviour, a sonnet implementer built it, and the tests passed at integration.

## What happened

The single opus final review, working from the full `review-package.sh` package, found two Critical issues:

1. **C1:** the gate read `evidence.md` from master's working tree, the branch being merged *into*. It should have read the source commit. A FAIL on the feature branch could pass whenever master happened to hold a stale PASS file, and a PASS could be missed entirely.
2. **C2:** the "last non-dash argument" parser could be bypassed. The bypasses included the `-m "<message>"` form used by `finishing-a-development-branch` itself, along with quoting and option-value tricks.

The fix pass replaced both:
- a quote-aware tokenizer that never evaluates input, stops at separators and redirections, skips option values, and gates every positional head;
- spec resolution from the source commit's objects (`rev-parse --verify`, `ls-tree`, `git show SOURCE:path`).

Each fix was proven RED→GREEN, which added 30+ assertions. The tests written up front had only exercised the happy-path command shapes the plan listed.

## What to do next time

- For any gate hook, write the Wave 0 tests adversarially:
  - include the exact command forms the project's own skills emit (`-m`, `--no-ff`, `-C`, octopus);
  - include quoting and option-value variants;
  - include one case where the source and target branches hold *different* versions of the gated file.
- Keep the single final review on the full package. It paid for itself here.

## Signals to watch for

- A hook that parses shell commands with a regex or "last argument" heuristic.
- A gate that reads a file from the working tree when the decision depends on a different ref.
- Review Focus items in a plan that list only inputs the author already thought of.
