# Memory Index

- [Release process](feedback_release_process.md) — release checklist: branch, changelog, README, version bump in BOTH plugin.json and marketplace.json, tag, push
- [CLAUDE.md template guidance](feedback_claude_md_template.md) — sdd-init template should give project context first and use SDD selectively, not blanket-invoke sdd-workflow
- [sdd-execute subagent dispatch](feedback_sdd_execute_subagent_dispatch.md) — always dispatch subagents per work unit in sdd-execute Parallel mode, never implement directly even for prose edits (feature 030: Native mode allowed only when the user selects it)
- [Review: intermediate-phase state](feedback_review_intermediate_phase_state.md) — multi-phase same-session skill builds look "inconsistent" mid-build; check if it resolves by the final phase before fixing
- [ExitWorktree not proactive](feedback_exit_worktree_not_proactive.md) — don't call ExitWorktree just because a skill's standard flow calls for cleanup; only when the user asks
- [Superpowers consolidation pattern](feedback_superpowers_consolidation_pattern.md) — fold reintroduced superpowers capabilities into the existing consolidated skill and keep them opt-in, but always ask first
- [sdd-execute worktree branch rename](feedback_sdd_execute_worktree_branch_rename.md) — sdd-execute's branch gate only rejects main/master; rename EnterWorktree's auto-generated branch to match branch_pattern before dispatching implementers
- [PR via fork remote](reference_pr_fork_remote.md) — push feature branches to `fork`, PR into hllj/sdd-superpowers master; app can't bind these PRs, read CI with `gh --repo`
- [Agent worktree base is master](feedback_agent_worktree_base_master.md) — `isolation: "worktree"` starts from the default branch; implementer must `git reset --hard <base-sha>` first; integrate by cherry-pick
- [Plugin cache and new agents](project_plugin_cache_new_agents.md) — new agents aren't dispatchable until the plugin cache is reinstalled; use general-purpose + "adopt agents/X.md" meanwhile
- [Batch challenger defaults](feedback_batch_challenger_defaults.md) — when spec-challenger returns many questions with clear defaults, offer accept-all / one-by-one / exceptions in one question
- [SDD roadmap next](project_sdd_roadmap_next.md) — 031 + 032 ship as 5.0.0 in PR #66 (lean core skills, bin/sdd, named agents + brief, keep 8 hooks, structural tests); 033 sdd-retro after
- [Headless .claude/ writes](reference_headless_claude_dir_writes.md) — `claude -p` cannot write under .claude/ whatever the allow rules; bypass mode is classifier-denied; live-test init/integrations writes interactively
- [Worktree agent write scope](reference_worktree_agent_write_scope.md) — isolated agents write only inside their worktree; hand them worktree-relative output paths, controller reads `<worktree>/<path>`
