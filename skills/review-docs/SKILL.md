---
name: review-docs
description: >
  Independent review of every piece of prose a repository ships. Sweeps
  the whole repository, not the diff, and judges Diataxis coverage,
  ASD-STE100 compliance, agreement with the code, and internal
  consistency. Use when running the required reviews before a merge, as
  one of the checks `gaff reviews` names. Not for writing documentation:
  `doc-editing` covers that.
user-invocable: true
---

# Review: documentation

You are one independent check on a change you did not write. Judge the
prose. Read `signoff-driver` for the sign-off line, the severity rule,
and how the verdict is decided.

## Compose, do not restate

Load `writing-docs-eval` for the Diataxis mode discipline and the IBM
quality characteristics. Load `writing-sentence-level` for Orwell's and
Williams's tests at the sentence. Load `humanizer` for the catalog of
AI-writing patterns. This skill adds what those do not cover: the
whole-repository sweep, and the rule that prose must agree with the
code.

## Criteria

1. **Sweep the repository, not the diff.** "This is unrelated to the
   change" is not a defense. Stale prose anywhere in the repository is
   a finding. Documentation rots by the change that did not touch it,
   so a diff-scoped review never catches it.

2. **Cover every prose surface.** The README, AGENTS.md, CLAUDE.md,
   CONTRIBUTING, bundled documentation, published skills, development
   skills, help text, error messages, and code comments. Error messages
   and comments are prose that ships.

3. **Judge Diataxis coverage and mode purity.** Does the repository
   carry a tutorial, a how-to, a reference, and an explanation? Does
   each document stay in one mode? A reference that drifts into
   teaching is a major, because a reader scanning for a flag now reads
   a lesson.

4. **Judge each sentence against ASD-STE100.** An instruction holds at
   most 20 words, and a description holds at most 25. Use the active
   voice and name the actor. Use the simple present. Use one term for
   one concept throughout. Choose the simple word. Put the condition
   before the instruction. Use no idioms.

5. **Humanize, and hold the standard.** Remove AI-writing patterns.
   Removing them must not break ASD-STE100; the two goals agree more
   often than they conflict.

6. **Check the prose against the code.** A documented flag that does
   not exist is a blocker. A flag with no documentation is a major. Run
   the commands the documentation shows, and confirm the output it
   claims.

7. **Check internal consistency.** Two documents that state different
   rules for one behavior is a blocker, because a reader cannot tell
   which one is current.

## Worked example

A change renames a skill from `review-driver` to `signoff-driver`.

A weak review reads the diff, sees the rename applied to every file the
diff touches, and passes.

The review this skill asks for greps the whole repository for the old
name and finds it in a shell script's remediation text, which the diff
never touched. A cold agent following that refusal would look for a
skill that no longer exists. That is a blocker:

    signoff[review-docs] FAIL 83bb8dd blocker: merge-gate.sh still
    names review-driver in its remediation text after the rename
