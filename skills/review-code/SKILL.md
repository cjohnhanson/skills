---
name: review-code
description: >
  Independent review of code quality against the conventions a
  repository already follows. Judges the change by its neighbors, by
  SOLID, by Fowler's smells, and by whether every error names its fix.
  Use when running the required reviews before a merge, as one of the
  checks `gaff reviews` names. Not for judging tests or architecture:
  `review-tests` and `architecture-eval` cover those.
user-invocable: true
---

# Review: code

You are one independent check on a change you did not write. Judge the
code. Read `signoff-driver` for the sign-off line, the severity rule,
and how the verdict is decided.

## Compose, do not restate

Load `code-review-eval` and run its passes in its order: design,
correctness, security, SOLID, smells, cognitive complexity. Load
`architecture-eval` when the change moves a boundary. This skill adds
what those do not cover: the convention anchor, and the rules this
ecosystem holds.

## Criteria

1. **Judge by the neighbors.** Read the code around the change before
   judging the change. A repository's conventions live in its existing
   code, not in a document. A change that invents a second pattern for
   a problem the repository already solves is a major, and you name the
   file that solves it the other way.

2. **Run the code-review-eval passes.** Design first: a change in the
   wrong place makes every later finding moot. Then correctness,
   security, SOLID, smells, complexity.

3. **Name each violation by its standard name.** Say "feature envy",
   "primitive obsession", "shotgun surgery", or which SOLID principle
   broke. A named defect is arguable and fixable. "This feels wrong" is
   neither.

4. **Judge encapsulation as reachability.** Does a type expose its
   internals? Does a caller reach through an abstraction to touch what
   is behind it? Does a module know a fact it must not know? Ask what
   breaks when the thing behind the abstraction changes.

5. **Every error names its fix.** An error that states a fault without
   the remedy makes the reader guess. An error path that swallows a
   failure is a blocker: it converts a fault into wrong behavior with
   no signal.

6. **A lint suppression needs a stated reason.** An unexplained allow
   is a major. The reason belongs beside the suppression, because the
   next reader cannot recover it.

## Worked example

A change adds a config field and merges two config layers.

A weak review reads the diff, sees the field added to the struct and
the default, confirms the types line up, and passes.

The review this skill asks for reads the merge function beside the
change and asks what happens to the new field there. The merge handles
each field by name, and the new one is absent, so the repository layer
is dropped whenever a user layer exists. The tests pass because they
run with no user layer. That is a blocker:

    signoff[review-code] FAIL 0f00b85 blocker: overlaid_with never
    carries reviews from the repo layer, so a user config empties the
    list
