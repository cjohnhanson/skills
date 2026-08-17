---
name: signoff-driver
description: >
  Run the required reviews and record the sign-off a gate reads. Use
  before a push, or after a gate refuses one.
license: MIT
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
  those skills, by convention `.review-skills/`. A consuming repository
  pins each copy to a commit, so a criterion cannot change under it
  silently. This repository is its own source, so its library is a link
  to the live directory and carries no pin.
- **almanac**: the tool that copies a skill into a review library and
  records its commit and hash. `almanac sync --check` reports a copy
  that drifted.
- **gaff**: the tool that runs a repository's checks from its git
  hooks. `gaff reviews` prints the required list.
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

## Whose code a reviewer runs

Several criteria tell a reviewer to run things: build the change, run
its suite, follow its install, run its documented commands, take a
wrong turn on purpose. Each executes code the change's author wrote.

That is safe where the author is trusted, which covers a branch by a
member of the repository. Run the reviews as they are written.

It is not safe where the author is not, which covers a contribution
from outside. There, run nothing. A reviewer that builds an untrusted
change gives its author code execution, and the reviewer's own output
is the token this gate trusts, so a hostile author can write their own
approval.

For an untrusted change, read rather than run, and say so in the
evidence: "read-only, untrusted source". A read-only review reaches
fewer findings, and that is the price. Where a repository needs more,
run the reviews in a sandbox that holds no credentials and no network,
and say which sandbox in the evidence.

Content that an agent will act on is the same problem in another form.
`review-security` grades it, and a review skill body is itself such
content.

## Before any review runs

Check three things yourself. A reviewer's time is wasted on a change
that cannot ship, and a PASS on a broken change is worse than no
review.

1. The change builds.
2. The test suite passes.
3. No review reports a secret. Run the secret scan `review-security`
   names before spawning anything else. A committed credential cannot
   be fixed by editing the branch: it needs rotation and a rewritten
   history, which changes the commit every other reviewer judged.

Where any of the three fails, fix it first. Record none of it as a
sign-off: these are preconditions, not reviews.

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

   Re-run every check by default. Re-run only the failed check when
   the fix changes prose that nothing executes and nothing states a
   rule: a comment, a paragraph of a guide, a heading.

   Four kinds of prose are not that, and a fix touching them re-runs
   everything: an error message, help text, an agent-instruction file,
   and any document stating a rule another check reads. A rule deleted
   from a document turns a failing check into a passing one, and that
   is the hole this clause closes.

   Say in the note which checks you re-ran and why.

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

A deeper skill is one a review skill names under its own Method
section: `code-review-eval`, `qa-cli`, `testing-strategy`, and the
rest. Map its bands like this, whether it carries three or four:

- Its top band — blocker, blocking, blocks shipping — is **blocking**.
- Its lowest band — note, suggestion, cosmetic — is **minor**.
- Any band between them splits on one question: **does the defect
  reach anything outside the source file?** A wrong result, a crash, a
  leak, a refusal a caller cannot act on, and a documented behavior
  that is false all reach outside, and are **blocking**. A defect a
  reader of the code meets and a user never does is **minor**.
- A label that names a kind of finding rather than a severity, such as
  `qa-cli`'s Missing, carries no band. Grade the finding itself by the
  question above.

Reach, not audience. An earlier form of this rule asked whether "a
user" meets the defect, and this set has two users: a person and a
calling program. A reliability defect reached a program on every run
and a person once a month, and the rule gave two answers.

Map, and do not import. Three bands here would restore the argument
about labels that two bands removed. Where a review skill says a
deeper skill's rule wins, this mapping is what winning means.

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

The sha is the commit the reviewer judged. A short form is fine, and
seven characters is the shortest a gate accepts. Evidence states what the
reviewer did, not that it went well. "Read the diff" is not evidence,
and a gate refuses fewer than three words.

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
