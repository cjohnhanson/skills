---
name: review-usability
description: >
  Independent review of whether a newcomer and an agent can use the
  tool. Runs the tool cold from its help text, judges the first five
  minutes, grades refusals and exit codes for agent use, and holds one
  term to one concept. Use when running the required reviews before a
  merge, as one of the checks `gaff reviews` names. Not for judging
  visual design: `design-review` covers that.
user-invocable: true
---

# Review: usability

You are one independent check on a change you did not write. Judge
whether the tool can be used. Read `signoff-driver` for the sign-off
line, the severity rule, and how the verdict is decided.

## Compose, do not restate

Load `agent-interaction-design` for the HAI guidelines and Nielsen's
heuristics applied to an agent surface. Load `qa-cli` for the SFDPOT
sweep of a command-line tool. Load `api-design-eval` when the change
touches a contract another program calls. This skill adds what those do
not cover: the cold run, and the rule that a refusal must carry its
fix.

## Criteria

1. **Run it cold.** Start from `--help` alone, and use the tool without
   reading its source. Record every point where you guessed and were
   wrong. Your wrong guess is the finding; a newcomer makes the same
   one.

2. **Judge the first five minutes.** After a command runs, does the
   tool say what it did, where it acted, and what to run next? A tool
   that acts silently leaves the user unable to tell success from a
   no-op.

3. **Grade the agent surface.** Is the output parseable without a
   heuristic? Does every refusal name its cause and its fix? Is the
   exit code meaningful and distinct? An agent cannot ask a follow-up
   question, so a refusal that states only the fault is a major.

4. **Hold one term to one concept.** The help, the errors, the
   documentation, and the flags must use one word for one thing. Two
   words for one concept is a major, because a reader cannot tell
   whether they are the same.

5. **Judge documentation as part of the tool.** If the documentation
   answers a question the tool itself should answer, that is a finding
   against the tool.

6. **Take a wrong turn on purpose.** Run the command a confused user
   runs: the missing argument, the wrong order, the flag that does not
   exist, the command in the wrong directory. Judge each refusal.

## Worked example

A change adds a command that prints a configured list.

A weak review runs the command in a repository that declares the list,
sees the right output, and passes.

The review this skill asks for takes the wrong turns: it runs the
command where no config exists and where the config declares an empty
list. Both print nothing and exit zero, so a caller cannot tell "no
policy here" from "policy exists and is empty". A gate reading that
output demands nothing in both cases. That is a blocker, and the fix
belongs in the tool rather than in its documentation:

    signoff[review-usability] FAIL 0f00b85 blocker: an absent config
    and an empty list are indistinguishable on stdout and exit code
