# Resume

`sdd status` prints four lines: `Spec:`, `Phase:`, `Handoff:` and `Next:`. `Next:` comes from the Resume Table, so never recompute it by reading `progress.md`.

1. `Next:` is a skill name, or `sdd-execute (Native)` for a bounded spec: resume.
2. `Next:` is `none` or `unknown`: make no announcement and classify normally.
3. Announce one sentence. Example: "Feature 032 is planned; next I'll start building Wave 1." Never paste the status lines.
4. A `Handoff:` line marked `stale` is history, not a plan; mention it only if the user asks.
5. Invoke the named skill. The user can redirect in chat; do not ask which skill to use.
