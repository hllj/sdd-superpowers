---
name: feedback-batch-challenger-defaults
description: When spec-challenger returns many questions that each have a recommended default, offer accept-all / one-by-one / accept-with-exceptions in a single question instead of asking each one separately
metadata:
  type: feedback
---

In feature 031, `spec-challenger` returned 8 questions, each with a recommended default. The `sdd-specify` reference says to ask them "one per message". Instead, a single question listed all 8 defaults and offered "Accept all / Go one by one / Accept with exceptions". The user chose "Accept all".

**Why:** the defaults were mechanical consequences of decisions the user had already made. Eight separate round trips would have added friction without giving the user any more control, and the "one by one" option kept full control available.

**How to apply:**
- When the challenger returns more than about 3 questions and each one has a clear recommended default, present the numbered list of defaults in one `AskUserQuestion`. Offer accept-all, one-by-one, and accept-with-exceptions.
- Record the outcome as a `Ruling:` in the spec's `progress.md`.
- Still ask one at a time when a question has no clear default or changes scope.
