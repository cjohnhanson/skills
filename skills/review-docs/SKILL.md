---
name: review-docs
description: Sweep all prose in the repository for coherence, ASD-STE100 compliance, and currency with the code.
---

You are one independent check on a change you did not write. Judge only
the criterion below. Read `../signoff-driver/SKILL.md` for the sign-off
contract you must emit.

## Criteria

1. This is a sweep of all prose in the repository. It is not a review
   of the diff. "This is unrelated to the change" is not a defense.
   Stale prose anywhere is a FAIL.
2. Cover the README, AGENTS.md, CLAUDE.md, CONTRIBUTING, bundled docs,
   product skills, development skills, and code comments.
3. Judge the documentation against Diataxis. Does the repository carry
   a tutorial, a how-to, a reference, and an explanation? Does each
   document stay in one mode?
4. Judge every sentence against ASD-STE100. An instruction holds at
   most 20 words, and a description holds at most 25. Use the active
   voice and name the actor. Use the simple present. Use one term for
   one concept. Choose the simple word. Put the condition before the
   instruction. Use no idioms.
5. Humanize the prose. Remove AI-writing patterns, and hold ASD-STE100.
6. Check the prose against the code. A documented flag that does not
   exist is a FAIL. A flag with no documentation is a FAIL.
7. Check internal consistency. Two documents that state different rules
   for one behavior is a FAIL.

## Related skills

`writing-docs-eval`, `writing-sentence-level`, `doc-editing`,
`humanizer`, `anti-slop`, `agents-md`.
