# Visual mockups

Use this when a question is about UI or layout and words are slower than a picture. There is no server and no browser step: mockups are shown inline in Claude Code.

## How

1. Decide per question. A UI, layout or screen-flow question gets mockups. A requirements, trade-off or concept question stays in text.
2. Show 2-3 mockups of the options side by side, as inline HTML or SVG widgets or as artifacts. Keep each one rough: structure and hierarchy, not polish.
3. Label every option and say which you recommend and why.
4. Ask which to take or what to change, as one chat question with the options.
5. Iterate on the chosen mockup in the dialogue until the user approves it, then record the decision in `prd.md` (Goals or Success Criteria) as plain text.

## Rules

- Offer nothing up front and set nothing up; just show the mockups when the question is visual.
- A mockup is a discussion aid. It never replaces an acceptance criterion in the spec.
- Keep the mockups out of the repository unless the user asks to keep them.
