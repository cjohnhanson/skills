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

8. **Read it as a stranger, and hunt session residue.** Take every
   noun phrase that reads like an established term and ask where a
   fresh reader learns it. A term the repository never defines is a
   finding, however natural it reads to the author.

   The common source is the work that produced the text. A correction,
   a debate, or a passing metaphor from the writing session hardens
   into vocabulary, and the author cannot see it because they were
   there. "The trifold gate matrix check" reads as a real thing to the
   person who coined it that afternoon, and as noise to everyone else.
   The tell is a definite article in front of a term the document
   never introduced: "the" says the reader already knows.

   Check invented compounds, capitalized phrases, and any word used in
   a private sense. Grade it a blocker when the reader must know the
   term to follow an instruction, and a major otherwise.

## Worked examples

### A rename leaves prose behind

A change renames a skill from `review-driver` to `signoff-driver`.

A weak review reads the diff, sees the rename applied to every file the
diff touches, and passes.

The review this skill asks for greps the whole repository for the old
name and finds it in a shell script's remediation text, which the diff
never touched. A cold agent following that refusal would look for a
skill that no longer exists. That is a blocker:

    signoff[review-docs] FAIL 83bb8dd blocker: merge-gate.sh still
    names review-driver in its remediation text after the rename

### Session residue reads as vocabulary

Documentation for a config field says the list names "a review skill
that the repository vendors", and elsewhere refers to "the vendored
library".

A weak review reads both sentences, follows them, and passes. They
parse, and the author's intent is recoverable.

The review this skill asks for greps the repository for where "vendor"
and "vendored library" are defined, and finds nothing. The term
arrived from a conversation about how the skills are distributed. A
reader who was not in that conversation meets "the vendored library"
with a definite article and no antecedent. That is a major, because
the surrounding instruction still works without the term:

    signoff[review-docs] FAIL 0f00b85 major: "the vendored library" and
    "vendors" appear as established terms and are defined nowhere in
    the repository
