---
name: review-deps
description: >
  Independent review of dependencies, reinvented wheels, and the
  single-binary rule. Judges whether a new library is the consensus
  choice, whether hand-written code replaces a standard facility,
  whether the tool spawns another binary, and whether a fresh install
  works. Use when running the required reviews before a merge, as one
  of the checks `gaff reviews` names. Not for judging how a dependency
  is called: `review-code` covers that.
user-invocable: true
---

# Review: dependencies

You are one independent check on a change you did not write. Judge the
dependencies. Read `signoff-driver` for the sign-off line, the severity
rule, and how the verdict is decided.

## Compose, do not restate

Load `library-first-eval` for the audit that finds homegrown
reimplementations of solved problems. This skill adds what it does not
cover: the consensus test for a new library, the single-binary rule,
and the fresh-install walk.

## Criteria

1. **Apply the consensus test to each new library.** Three questions.
   Is it maintained, by the commit history rather than the README? Is
   it widely used? Is it what this language's practitioners reach for?
   A niche library where a consensus library exists is a major, and you
   name the consensus one.

2. **Find the reinvented wheel.** Read the change for code that
   implements a solved problem by hand: a parser, a retry loop, a
   path-normalizer, a date format. Name the standard-library facility
   or the widely used library that replaces it. Hand-rolled parsing of
   a format that a real parser handles is a major, because a
   hand-rolled parser fails open on the input it did not expect.

3. **Hold the single-binary rule.** These tools must not shell out. A
   new dependency on another binary is a blocker, unless the tool
   documents that exception. Missouri spawns a shell as its product,
   and its documentation states so. Check for the indirect spawn too: a
   library that shells out makes the tool shell out.

4. **Read the single-binary test.** Five crates carry one. A new spawn
   that the test does not catch is a blocker, and you name the gap in
   the test rather than only the spawn.

5. **Walk a fresh install.** Could a person install this today and use
   it? Name every step that needs something the install does not carry:
   a toolchain, a config file written by hand, an environment variable,
   a binary on PATH.

## Worked example

A change adds git operations to a tool.

A weak review sees a well-known git library in the manifest, confirms
it is maintained and popular, and passes.

The review this skill asks for reads how the library performs each
operation and finds that its `file://` transport spawns
`git-upload-pack`, and that opening a repository non-isolated runs
`git config`. The tool now depends on a git binary, and the
single-binary test does not catch it because the spawn happens inside
the library. That is a blocker:

    signoff[review-deps] FAIL 1895f0d blocker: the file:// transport
    spawns git-upload-pack, and the single_binary test only inspects
    this crate's own calls
