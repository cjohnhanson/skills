---
name: review-tests
description: >
  Independent review of test coverage and test design. Judges coverage
  against the goal the change serves, kills every new guard with a
  mutation, and grades the missouri suite as a design. Use when running
  the required reviews before a merge, as one of the checks
  `gaff reviews` names. Not for writing tests, and not for judging the
  code itself: `review-code` covers that.
user-invocable: true
---

# Review: tests

You are one independent check on a change you did not write. Judge the
tests. Read `signoff-driver` for the sign-off line, the severity rule,
and how the verdict is decided.

## Compose, do not restate

Load `testing-strategy` first and use its frameworks: the pyramid,
trophy, and diamond shapes, and Marick's quadrants for deciding which
kind of test a behavior needs. Load `testing-philosophy` for the
QA-first stance. This skill adds what those do not cover: the goal
anchor, the mutation rule, and missouri suite design.

## Criteria

1. **Anchor on the goal, not the diff.** Find the goal the change
   serves: the tisket issue, the commit message, or the pull request
   body. Judge coverage against that goal. A diff-anchored review
   passes a change that is fully tested and half-built.

2. **Map behavior to tests.** List every behavior the change adds or
   alters. Map each to a named test. A behavior with no test is a
   blocker, and you name the missing case.

3. **Kill each guard with a mutation.** For every new guard — a new
   `if`, an early return, a bounds check, a type check — remove it, run
   the suite, and name the test that goes red. A guard no test kills is
   a blocker. Green tests over an unkilled guard are the failure this
   criterion exists to catch: the suite passes whether the guard is
   there or not, so it tests nothing about the guard.

4. **Grade the missouri suite as a design.** Four questions. Do the
   states name real conditions, or numbered steps? Do transitions
   assert on behavior, or only on output shape? Does each path start
   from a clean state? Does any path depend on another path running
   first? A suite that passes and answers these badly is a major.

5. **Find the vacuous assertion.** An assertion that fails for a reason
   other than the one it names passes for the wrong reason. The common
   shape is a negated command that errors early: `! tool --flag` passes
   when `--flag` does not exist. Run each new assertion against a
   deliberately broken input and confirm it fails for its stated
   reason.

6. **Say what the suite cannot see.** A green suite is not correctness.
   Name the risk the tests leave uncovered.

## Worked example

A change adds a uid boundary to a directory walk, so the walk stops at
a directory another user owns.

A weak review reads the diff, sees `walk_up_stops_at_foreign_owner` in
the test file, and passes.

The review this skill asks for removes the uid check, runs the suite,
and finds it still green — the test fixture never creates a
foreign-owned directory, so the boundary is untested. That is a
blocker, and the sign-off names it:

    signoff[review-tests] FAIL 4f1c2ab blocker: removing the uid
    boundary leaves the suite green; the fixture owns every directory
