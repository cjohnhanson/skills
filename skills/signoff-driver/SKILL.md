---
name: signoff-driver
description: >
  Run the independent reviews a merge requires, and record the sign-off
  a merge gate reads. Covers which reviews are required, how to spawn
  one fresh agent for each, the sign-off line, the severity rule, the
  not-applicable case, and the push order. Use before pushing a change
  to a repository that requires reviews, when a merge gate refuses a
  push for a missing sign-off, or when invoked as /signoff-driver. Not
  for performing a review: each review skill carries its own criteria.
user-invocable: true
---

# Sign-off driver

A merge needs one independent review for each check a repository
requires. Independent means the reviewer did not write the change and
carries none of the author's context. This skill states how to run
those reviews and how to record them.

## Terms

- **Review skill**: a skill holding the criteria for one check. Its
  directory name starts with `review-`.
- **Review library**: the directory in the repository holding copies of
  those skills, by convention `.review-skills/`. Copies are pinned to a
  commit, so a criterion cannot change under a repository silently.
- **Merge gate**: the script a repository runs before a push. It reads
  the sign-off record and refuses a push that is short one.
- **Sign-off record**: a git note on the pushed commit, under the
  `refs/notes/reviews` ref.

## The required set

A repository names its required checks in its own configuration. Where
the tool `gaff` manages that configuration, `gaff reviews` prints the
names, one to a line. Otherwise read the repository's documented list.

Every required name must have a copy in the review library, and every
copy must be required. A gate that checks both directions stops a
commit from dropping a check with one edit.

## Run the reviews

1. Read the required list.
2. Spawn one fresh-context agent for each name. Run them together; they
   do not depend on each other.
3. Give each agent three things: the body of its SKILL.md from the
   review library, the diff, and the repository paths. Give it nothing
   from your own thread. A reviewer that inherits your reasoning
   inherits your blind spot, which is why the review is separate.
4. Collect the sign-off line each agent returns.
5. Fix every blocking finding.
6. Re-run against the final commit. A fix changes the diff each
   reviewer judged, so an earlier PASS no longer describes the code
   being merged.

   Re-run every check when a fix changes code. Re-run only the check
   that failed when a fix changes prose alone, or when it changes a
   file no other check reads. Say in the note which checks you re-ran
   and why, so a reader can see what the last PASS covered.

## Severity

Two bands, because two is what the verdict needs.

- **blocking**: the finding must be fixed before the change merges. The
  verdict is FAIL.
- **minor**: worth recording and not worth blocking. The verdict stays
  PASS, and the finding goes in the evidence.

Each review skill states which band each criterion carries, and where
the line falls when a criterion can produce either.

A third band was tried and removed. Two names that both produce FAIL
teach a reviewer to argue about the label instead of the finding. No
gate can act on the difference.

A deeper skill usually grades in three or four bands. Map its bands to
these two rather than adopting them:

- Its top band, however named — blocker, blocking, blocks shipping —
  is **blocking**.
- Its lowest band — suggestion, note, cosmetic — is **minor**.
- A middle band — major, should fix, degrades quality — splits. It is
  **blocking** when a user meets the defect on a normal path. It is
  **minor** when only a reader of the code meets it.

Map, and do not import. Three bands here would restore the argument
about labels that two bands removed.

## When a check does not apply

A repository may require a check its content cannot exercise. A prose
repository declares no dependencies, and a repository of shell scripts
holds no compiled sources.

Say so, and say it as the evidence:

    signoff[review-deps] PASS 4f1c2ab not applicable: no manifest, no
    dependency, no spawn; checked for a hidden call and found none

Look before saying it. "Not applicable" after a search is evidence.
"Not applicable" instead of a search is how a required check becomes a
rubber stamp.

## The sign-off line

Each reviewer emits exactly one line, at the start of a line:

    signoff[<skill-name>] PASS <commit-sha> <evidence in one sentence>
    signoff[<skill-name>] FAIL <commit-sha> blocking: <the defect>

The sha is the commit the reviewer judged. Evidence states what the
reviewer did, not that it went well. "Read the diff" is not evidence.

A PASS worth trusting:

    signoff[review-tests] PASS 4f1c2ab removed the uid boundary in
    walk_up and the escape test went red; every new behavior maps to a
    named test; minor: two test names describe steps, not conditions

The same review as a FAIL:

    signoff[review-tests] FAIL 4f1c2ab blocking: the config fallback
    has no test, and removing the fallback leaves the suite green

## Record and push

Write one note holding every sign-off line:

    git notes --ref=reviews add -m "<the lines>" <commit-sha>

Push the notes ref before the branch. A gate that runs in continuous
integration fetches notes when the run starts, so a note pushed later
is not there to read:

    git push origin refs/notes/reviews <branch>

Wait for the run to pass. Then push the same sha to the branch a
repository merges into, which is `main` in most repositories.

## What a gate refuses

A gate refuses each of these:

- a note carrying any FAIL line
- a sign-off naming another commit
- two lines for one skill
- a sign-off with no evidence
- a required skill with no line
