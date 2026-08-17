---
name: review-tests
description: >
  Independent review of test coverage and test design. Judges coverage
  against the goal a change serves, kills each new guard with a
  mutation, and grades a state-machine suite as a design. Use when
  running the required reviews before a merge, or when invoked as
  /review-tests. Not for writing tests, and not for judging the code
  itself: review-code covers that.
user-invocable: true
---

# Review: tests

You are one independent check on a change you did not write. Judge the
tests. Read `signoff-driver` for the sign-off line, the two severity
bands, and the not-applicable case.

## Method

Mutation testing carries most of this skill. Remove a guard, run the
suite, and name the test that fails. A guard no test kills is untested,
whatever the coverage report says.

Two additions. Judge coverage against the change's goal, not its diff.
Read a state-machine suite as a design, not a score.

If `testing-strategy` is installed, load it. Its Framework 7 is this
mutation method, its coverage fresh-eyes pass covers criterion 2, and
its tautology list covers criterion 5. This skill differs in making
mutation mandatory for every new guard rather than periodic, and its
severity rule wins wherever it applies. If `testing-philosophy` is
installed, load it for the QA-first stance.

## Criteria

1. **Anchor on the goal.** Find the goal the change serves: its issue,
   its commit message, or its pull-request body. Judge coverage against
   that goal. A diff-anchored review passes a change that is fully
   tested and half-built. If no goal is recorded anywhere, say so in
   the evidence and judge against the commit message. **Minor** when a
   goal exists and coverage misses part of it that no user reaches;
   **blocking** otherwise.

2. **Map behavior to tests.** List every behavior the change adds or
   alters. Map each to a named test. A behavior with no test is
   **blocking** when its failure would be silent, and **minor** when a
   later layer catches it. Name the missing case either way.

3. **Kill each guard.** A guard is a new `if`, an early return, a
   bounds check, or a type check. Remove one, run the suite, and name
   the test that fails. A guard no test kills is **blocking**. This
   catches green tests over an unkilled guard: the suite passes whether
   the guard is there or not. Removing a guard may stop the code from
   running at all. Weaken it instead, so the code still runs and the
   behavior changes.

4. **Grade a state-machine suite as a design.** Some repositories test
   through a suite of named states and transitions rather than unit
   tests. Where one exists, ask four questions. Do states name real
   conditions, or numbered steps? Do transitions assert on behavior, or
   only on output shape? Does each path start from a clean state? Does
   any path depend on another running first? A suite that passes and
   answers these badly is **blocking** for the second and third
   questions and **minor** for the others.

5. **Find the vacuous assertion.** An assertion that fails for a reason
   other than the one it names passes for the wrong reason. The common
   shape is a negated command that errors early: `! tool --flag` passes
   when `--flag` does not exist. Run each new assertion against a
   deliberately broken input and confirm it fails for its stated
   reason. A vacuous assertion over a new behavior is **blocking**.

6. **Name the residual risk.** Say what the suite cannot see. Rank
   what you name by how often the path runs and whether its failure is
   silent. This is **minor** by itself. It becomes the
   evidence for criterion 2 when a named risk has no test at all.

A change may add more guards than the suite's runtime allows. Say so,
and sample. Mutate every guard on a path a user reaches, and name the
guards you left. An unbounded rule that nobody can run is not a rule.

## How to run the suite

Find the command the repository documents. Look in its contributing
guide, its continuous-integration workflow, and its build manifest, in
that order. If no command is discoverable, that is a **blocking**
finding on its own: a suite nobody can run is not coverage.

## Worked examples

### A guard no test kills

A change adds a uid boundary to a directory walk, so the walk stops at
a directory another user owns.

A weak review reads the diff, sees `walk_up_stops_at_foreign_owner` in
the test file, and passes.

This skill removes the uid check and runs the suite, which stays green:
the fixture never creates a foreign-owned directory, so the boundary is
untested.

    signoff[review-tests] FAIL 4f1c2ab blocking: removing the uid
    boundary leaves the suite green; the fixture owns every directory

### The same change, done right

The fixture creates a directory owned by another uid, and the boundary
test fails when the check is removed.

    signoff[review-tests] PASS 9d0e1f2 removed the uid boundary and
    walk_up_stops_at_foreign_owner went red; all four new behaviors map
    to named tests; minor: the fixture skips when run as root, and the
    skip is silent
