# ADR-032-agent-dispatch-briefs: Named Agents With Tool Limits, Brief/Report Files, and Short Replies

**Status:** Accepted
**Date:** 2026-12-04
**Feature:** 032-lean-plugin-rewrite

## Context

The plugin ships three named agents. Each has a problem:

- **`implementer`** (sonnet) works well, but it reads `plan.md` itself, and its report size is unbounded. Every report lands in the controller's context.
- **`spec-challenger`** (opus) calls itself read-only, but it inherits every tool, Write and Edit included.
- **`code-reviewer`** (opus) still carries upstream's generic description and a "Senior Code Reviewer / SOLID" body. The SDD evidence mode is appended at the end.

The SubagentStart hook injects the active spec into every subagent, unrelated Explore or guide agents included.

Upstream superpowers 6.4.1 takes a different approach:

- no `agents/` directory;
- an inline prompt template per skill, with an explicit model;
- a `task-brief` script that extracts one task into a file;
- the full report goes to a file, and the reply stays under 15 lines;
- "never paste prior tasks' history". One real dispatch was 42k characters, 99% of it history.

Claude Code agent frontmatter supports `tools`, `disallowedTools` and `model`. Plugin agents ignore `hooks`, `mcpServers` and `permissionMode`. SubagentStart supports a matcher on agent type. `additionalContext` is capped at 10,000 characters.

## Options Considered

### Option A: Inline prompt templates, like superpowers

**Pros:** Each skill owns its prompt. Upstream already uses this pattern.
**Cons:**

- No frontmatter pins for model and tools, so every dispatch must repeat them correctly.
- A SubagentStart matcher cannot target SDD agents by name.

### Option B: Named agents plus brief/report dispatch (chosen)

- **Tool limits.** Keep the three agents, with tools pinned in frontmatter:
  - `implementer`: `disallowedTools: Agent`;
  - `spec-challenger`: `Read, Grep, Glob`;
  - `code-reviewer`: `Read, Grep, Glob, Bash`.
- **Reviewer body.** Rewrite `code-reviewer` around the review package. It re-runs tests and coverage itself, then produces the AC→test matrix, a verdict per Review Focus item, findings graded Critical, Important or Minor, uncovered branches, and a "Declined to judge" list.
- **Dispatch prompt.** Every dispatch uses the same shape:
  - one line of context;
  - `Read first: .sdd/briefs/<task>.md`, the brief produced by `sdd brief`;
  - only the prior decisions this task consumes;
  - the worktree and base SHA;
  - `Write your full report to: .sdd/reports/<task>.md`;
  - a reply of at most 15 lines.
- **Hook scope.** SubagentStart matches only `implementer|spec-challenger|code-reviewer`.

**Pros:**

- Model and tools are enforced by the agent file.
- Controller context stays small.
- Hook injection is scoped to the agents that need it.

**Cons:**

- Brief and report files add a `.sdd/` working directory.
- Dispatch prompt quality still depends on the controller following the shape.

### Option C: Fix only the defects (tools, reviewer body)

**Pros:** Smallest change.
**Cons:** Context bloat from full reports and plan reads remains. So does untargeted SubagentStart injection.

## Decision

**We chose Option B.** Frontmatter pins remove a whole class of dispatch mistakes: wrong model, writable challenger. Brief/report files and short replies target the context cost that upstream measured. The matcher stops injecting SDD context into unrelated agents.

## Consequences

- `sdd-execute/references/dispatch.md` is the single place the dispatch shape is defined. `agents/implementer.md` describes the same contract from the receiving side.
- The brainstorm PRD reviewer stays an inline general-purpose template, but with an explicit `model: sonnet`.
- Parallel waves in worktrees, cherry-pick integration, one final review and one fix pass are unchanged (ADR 030).
- If Claude Code adds per-dispatch tool overrides that widen frontmatter tools, revisit the tool pins.
