---
name: sdd-integrations
description: Use when a user wants to connect their own custom Claude Code skill (e.g. a Jira or Confluence skill) to a point in the SDD lifecycle, or asks what custom skill integrations are registered
---

# SDD Integrations

## Steps

1. Scan `~/.claude/skills/` and the project's `.claude/skills/` for candidate skills.
2. Drop candidates already listed in `.claude/integrations.md` and candidates bundled with this plugin: a candidate is bundled when its resolved `SKILL.md` path sits under this plugin's `skills/` directory. Compare resolved paths, not names.
3. Read each remaining candidate's `description` and recommend one trigger skill:
   - ticket or issue wording: `sdd-specify`, over `sdd-review`;
   - doc or wiki wording: `sdd-review`, over `finishing-a-development-branch`;
   - several matches: the earliest lifecycle stage among them.
4. Ask the user one chat question per candidate: confirm the recommendation, pick another SDD skill name, or skip.
5. Append the confirmed row to `.claude/integrations.md`. When the file is missing, create it from the `sdd-init` template `integrations.md` first.
6. Tell the user in plain language what was registered. When asked what is registered, read the file and summarise it.

## Gates

- Manifest format: a GFM table with exactly the columns `Trigger Skill`, `Custom Skill` and `Purpose`, in that order.
- Append-only: never edit or remove an existing row; users may hand-edit the file.
- No literal `|` in any column value; the detection hook splits on every `|` and does not honour `\|`.
- Register nothing without the user's explicit confirmation of the trigger skill. A typo in the name is accepted and simply never matches.
- Run only on request, never from a hook or another skill.

## References

None. The only template is `sdd-init/templates/integrations.md`, read when the manifest is missing.
