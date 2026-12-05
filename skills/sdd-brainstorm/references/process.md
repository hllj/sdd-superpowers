# Brainstorm process

## Which decisions get an ADR

A decision gets its own ADR when at least one holds:

- Hard to reverse: a database, framework or auth provider.
- Genuinely competing options with real trade-offs.
- A later feature will plausibly need to know why.

A choice already used everywhere in the project, a naming convention or a one-line default does not. Write it inline in the PRD.

## Investigating a decision

Investigate before writing the ADR. Cite evidence ("native TypeScript support and we already use it for X", never "it is popular"), name uncertainty, and commit to one recommendation.

| Kind | Cover |
|---|---|
| Library or framework | 2-4 candidates; license, maturity, maintenance; fit with the existing stack; benchmarks if they exist |
| Performance | The critical path, expected load and concurrency, likely bottlenecks, caching or indexing options |
| Security | Threat vectors, OWASP guidance for this feature type, auth needs, data sensitivity and compliance |
| Integration | The external API's limits, auth and formats; failure modes; SDK versus raw HTTP |

Stay on the idea at hand. Do not research hypothetical future needs.

## Writing the files

1. `NNN` is the number `sdd new` gave the spec; use it for every ADR of this feature.
2. ADRs go to `docs/adr/<NNN>-<slug>.md`, created if missing. The slug names the decision, for example `choose-search-backend`.
3. `prd.md` links each ADR with a one-line summary of what was decided.
4. A new ADR that replaces an old one sets the old ADR's Status to `Superseded by <NNN-slug>`.
5. Before the review loop, check that both files contain every template section in order.

## New technical question later

If a question surfaces after the spec exists, for example during planning, run this skill narrowly for that decision: one more ADR, no full re-run.

### Progress lines

Run each as an agent step. Re-entry rules are owned by `sdd-superpowers:sdd-workflow`.

- Entry, after `sdd new`: `sdd progress add <spec-dir> "Phase: brainstorm — started — <date>"`
- Approval of the PRD and every ADR: `sdd progress add <spec-dir> "Phase: brainstorm — complete — <date>"`
