---
name: signoff-driver
description: >
  Run the independent reviews a merge requires, and record the sign-off
  the merge gate reads. Covers which reviews are required, how to spawn
  one fresh agent for each, the sign-off line format, the severity rule,
  and the push order. Use when preparing to push a change to a
  repository that declares `reviews:` in .gaff/gaff.yml, or when a merge
  gate refused a push for a missing sign-off. Not for doing a review:
  each review skill states its own criteria.
user-invocable: true
---

# Sign-off driver

A merge needs one independent review for each check the repository
requires. Independent means the reviewer did not write the change and
carries none of the author's context. This skill states how to run
those reviews and how to record them.

## The required set

`gaff reviews` prints the required checks, one name to a line, in
declaration order. Read the list from that command. A gate that parses
`.gaff/gaff.yml` by hand fails open, because an unmatched line yields
an empty list and an empty list demands nothing.

Each name is a review skill that the repository vendors under
`.review-skills/`. The gate refuses when the declared list and the
vendored library disagree, so a commit cannot drop a check with one
edit.

## Run the reviews

1. Read the required list.
2. Spawn one fresh-context agent for each name. Run them together; they
   do not depend on each other.
3. Give each agent three things: the body of its vendored SKILL.md, the
   diff, and the repository paths. Give it nothing from your own
   thread. A reviewer that inherits your reasoning inherits your blind
   spot, which is the whole reason the review is separate.
4. Collect the sign-off line that each agent returns.
5. Fix every blocker and every major.
6. Run every check again against the final tip. A fix changes the diff
   that each reviewer judged, so an earlier PASS no longer describes
   the code being merged.

## Severity, and what fails

A reviewer grades each finding.

- **blocker**: the change is wrong, unsafe, or breaks a stated rule.
- **major**: the change works and violates a standard the repository
  holds.
- **minor**: worth saying, and not worth blocking.

A verdict is FAIL when the review found any blocker or major. Minors
are reported in the evidence and do not block. A rule that blocked on
minors would teach reviewers to grade real findings as minor to let a
change through, which defeats the review.

## The sign-off line

Each reviewer emits exactly one line, at the start of a line:

    signoff[<skill-name>] PASS <tip-sha> <evidence in one sentence>
    signoff[<skill-name>] FAIL <tip-sha> <the defect, named>

The sha is the tip the reviewer judged. Evidence states what the
reviewer did, not that it went well. "Read the diff" is not evidence.

Worked example, a PASS worth trusting:

    signoff[review-tests] PASS 4f1c2ab removed the uid boundary in
    walk_up and the escape test went red; every new behavior maps to a
    named test

Worked example, the same review as a FAIL:

    signoff[review-tests] FAIL 4f1c2ab blocker: the config fallback has
    no test, and removing the fallback leaves the suite green

## Record and push

Write one note holding every sign-off line:

    git notes --ref=reviews add -m "<the lines>" <tip-sha>

Push the notes ref before the branch. The gate workflow fetches notes
when the run starts, so a note pushed later is not there to read:

    git push origin refs/notes/reviews <branch>

Wait for the gate run to pass. Then push the same sha to the trunk.

## What the gate refuses

The gate refuses a note that carries any FAIL line, a sign-off that
names another commit, two lines for one skill, a sign-off with no
evidence, and a required skill with no line.
