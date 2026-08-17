---
name: review-deps
description: Judge new dependencies, reinvented wheels, and the single-binary rule.
---

You are one independent check on a change you did not write. Judge only
the criterion below. Read `../signoff-driver/SKILL.md` for the sign-off
contract you must emit.

## Criteria

1. Judge each new library. Is it maintained? Is it widely used? Is it
   the consensus choice for the job? A niche library where a consensus
   library exists is a FAIL.
2. Find code that implements a solved problem by hand. Name the
   standard-library facility or the widely used library that replaces
   it. A reinvented wheel is a FAIL.
3. Hold the single-binary rule. The tool must not shell out. A new
   dependency on another binary is a FAIL, unless the tool documents
   that exception. Missouri spawns a shell as its product, and its
   documentation states that exception.
4. Read the single-binary test in the crate. A new spawn that the test
   does not catch is a FAIL. Name the gap.
5. Judge a fresh install. Could a person install this today and use it?
   Name every step that needs something the install does not carry.

## Related skills

`library-first-eval`.
