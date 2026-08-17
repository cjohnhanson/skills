---
name: review-usability
description: >
  Independent review of whether a newcomer and an agent can use a tool.
  Runs the tool cold from its help text, measures time to first
  success, grades refusals and exit codes for programmatic use, and
  holds one term to one concept. Use when running the required reviews
  before a merge, or when invoked as /review-usability. Not for judging
  visual design: design-review covers that.
user-invocable: true
---

# Review: usability

You are one independent check on a change you did not write. Judge
whether the tool can be used. Read `signoff-driver` for the sign-off
line, the two severity bands, and the not-applicable case.

## Method

Run the tool before reading its source. Your wrong guesses are the
findings, because a newcomer makes the same ones, and reading the
source destroys your ability to make them.

Then three named lenses. **Time to first success**: how long from
first contact to one useful result. **Nielsen's heuristics**,
particularly error recovery and consistency. **The product oracle**:
does the tool agree with itself across its help, its errors, and its
documentation?

If `qa-cli` is installed, load it; its exploratory phases cover
criteria 1, 4, and 6, and its severity rule wins there. If
`agent-interaction-design` is installed, load it for criterion 3. If
`api-design-eval` is installed, load it when the change touches a
contract another program calls.

## Criteria

1. **Run it cold.** Start from `--help` alone. Record every point where
   you guessed and were wrong. A wrong guess that loses data or reaches
   the wrong target is **blocking**; one that wastes a minute is
   **minor**.

2. **Measure time to first success.** Count the steps from first
   contact to one useful result, and name what each step required that
   the help text did not supply. More than three such steps is
   **blocking**: a tool nobody can start is not usable. After a command
   runs, judge whether the tool says what it did and where it acted. A
   tool acting silently is **blocking**, because a user cannot tell
   success from a no-op.

3. **Grade the surface a program sees.** Is the output parseable
   without a heuristic? Does every refusal name its cause and its fix?
   Is the exit code meaningful and distinct? A program cannot ask a
   follow-up question, so a refusal stating only the fault is
   **blocking** where the fix is not obvious, and **minor** otherwise.
   Two states that a caller cannot tell apart from output and exit code
   together are **blocking**.

4. **Hold one term to one concept.** The help, the errors, the
   documentation, and the flag names must use one word for one thing.
   **Blocking** when two words for one concept appear in one workflow,
   **minor** when they sit in different documents.

5. **Judge documentation as part of the tool.** If the documentation
   explains a step the tool could have made unnecessary, say which
   change to the tool would delete the paragraph. **Minor**, unless the
   step is required for correct use and easy to miss.

6. **Take a wrong turn on purpose.** Run the command a confused user
   runs: the missing argument, the wrong order, a flag that does not
   exist, the command in the wrong directory. Judge each refusal by
   criterion 3.

## Worked examples

### Two states one caller cannot separate

A change adds a command printing a configured list.

A weak review runs it where the list is configured, sees the right
output, and passes.

This skill takes the wrong turns: it runs the command where no config
exists and where the config declares an empty list. Both print nothing
and exit zero. A caller cannot tell "no policy here" from "policy
exists and is empty", so a gate reading that output requires nothing in
both cases.

    signoff[review-usability] FAIL 0f00b85 blocking: an absent config
    and an empty list are indistinguishable on stdout and exit code

### The same command, after the split

    signoff[review-usability] PASS 62628cd ran it cold from --help in
    six states including no config and a truncated one; each exit code
    is distinct and each refusal names its fix; first success took one
    step; minor: the error says "repo" where the docs say "repository"
