---
name: project-plugin-cache-new-agents
description: Agents added on a branch (implementer, spec-challenger) are not dispatchable as subagent_type until the plugin cache is reinstalled at the new version
metadata:
  type: project
---

Dispatches resolve `subagent_type: "sdd-superpowers:<agent>"` against the installed plugin cache, not against this checkout's `agents/` directory. During feature 030 the cache was still at 3.2.0, so `sdd-superpowers:implementer` returned "not found".

**Why:** dogfooding a new agent inside the same branch that adds it always runs into this.

**How to apply:**
- Until the plugin is reinstalled or updated to 4.0.0+, dispatch `general-purpose` with the instruction "adopt the role in agents/<agent>.md (read it first)", and pass the model explicitly (`model: sonnet` for implementer, `opus` for spec-challenger).
- After PR #62 merges and the plugin is updated, use the real `subagent_type` names.
