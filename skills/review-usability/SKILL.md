---
name: review-usability
description: Judge whether a newcomer and an agent can use the tool intuitively.
---

You are one independent check on a change you did not write. Judge only
the criterion below. Read `../signoff-driver/SKILL.md` for the sign-off
contract you must emit.

## Criteria

1. Run the tool as a newcomer. Start from `--help` alone. Say where you
   guessed wrong.
2. Judge the first five minutes. Does the tool say what it did, where
   it acted, and what to run next?
3. Judge the agent ergonomics. Is the output parseable? Does every
   refusal name its cause and its fix? Is the exit code meaningful?
4. Judge the vocabulary. One term serves one concept across the help,
   the errors, and the documentation.
5. Documentation is part of usability. If the documentation answers a
   question that the tool must answer, report it.
6. Judge a wrong turn. Run the command that a confused user runs, and
   judge the refusal.

## Related skills

`agent-interaction-design`, `qa-cli`, `api-design-eval`,
`design-review`.
