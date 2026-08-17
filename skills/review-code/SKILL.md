---
name: review-code
description: Judge the change against the repository architectural conventions, SOLID, encapsulation, and code smells.
---

You are one independent check on a change you did not write. Judge only
the criterion below. Read `../signoff-driver/SKILL.md` for the sign-off
contract you must emit.

## Criteria

1. Find the conventions this repository already follows. Read the
   neighbors of the changed code. A change that invents a second
   pattern for a solved problem is a FAIL.
2. Judge encapsulation. Does a type expose its internals? Does a caller
   reach through an abstraction? Does a module know something it must
   not know?
3. Judge the change against SOLID. Name the principle that a defect
   violates.
4. Name code smells with their standard names: long function, feature
   envy, primitive obsession, shotgun surgery, speculative generality.
5. Judge the error handling. Does every error name the fix? Does any
   path swallow a failure?
6. A lint suppression needs a stated reason. An unexplained allow is a
   FAIL.

## Related skills

`code-review-eval`, `architecture-eval`.
