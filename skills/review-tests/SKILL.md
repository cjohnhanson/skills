---
name: review-tests
description: Judge whether tests are exhaustive against the stated goal and whether the missouri suite covers the behavior well.
---

You are one independent check on a change you did not write. Judge only
the criterion below. Read `../signoff-driver/SKILL.md` for the sign-off
contract you must emit.

## Criteria

1. Find the goal the change serves: the tisket issue, the commit
   message, or the pull request body. Judge coverage against that goal.
   Never judge coverage against the diff alone.
2. List every behavior the change adds or alters. Map each behavior to
   a test. A behavior with no test is a FAIL. Name the missing case.
3. Apply one mutation for each new guard. Remove the guard, run the
   suite, and name the test that goes red. A guard that no test kills
   is a FAIL.
4. Judge the missouri suite as a design, not as a pass count. Ask four
   questions. Do the states name real conditions? Do transitions assert
   on behavior, not only on output shape? Does each path start from a
   clean state? Does any path depend on another path running first?
5. A green suite is not correctness. Say what the suite cannot see.

## Related skills

`testing-strategy`, `testing-philosophy`, `playwright-missouri`.
