# Review sign-off _(skills)_

Refuses a git push until a separate agent has reviewed the change and
recorded what it found.

[Install](#install-it) • [The six reviews](#the-six-reviews) • [Why, and why not](#why-and-why-not)

```console
$ git push origin main
signoff-gate: no PASS sign-off for review-tests on c00f67e.
  Run the required reviews, then record them on c00f67e:
    git notes --ref=reviews add -m 'signoff[<skill>] PASS c00f67e <evidence>' c00f67e
  One line for each name in .review-skills/required.
  The signoff-driver skill states the whole procedure.
error: failed to push some refs to 'origin'
```

An agent that reviews its own work approves it. This runs each review in
a separate agent that sees the change and nothing else, and holds the
push until every one has signed off on the exact commit going out.

## How it works

Each reviewer emits one line:

```
signoff[<skill-name>] PASS <tip-sha> <evidence in one sentence>
```

Those lines go into a git note on the commit being pushed. A pre-push
hook reads the note and compares it against the reviews the repository
requires. The push proceeds when every required review has a PASS line
naming that commit:

```console
$ git push origin main
signoff-gate: ok, enforced on c00f67e: review-tests
```

The hook refuses a note that carries a FAIL line, names a different
commit, holds two lines for one review, or offers evidence under three
words. It reads the required list and the criteria out of the commit
itself, so an edit sitting in the working tree changes nothing.

It cannot tell a real review from a fabricated note. What it changes is
what an agent acting in good faith does before writing one.

## Install it

You need git, a POSIX shell, and `mktemp`. From the root of the
repository you want gated:

```sh
src=$(mktemp -d)
git clone -q https://github.com/cjohnhanson/skills.git "$src"

mkdir -p .review-skills scripts
cp -r "$src/skills/review-tests" .review-skills/
cp -r "$src/skills/signoff-driver" .review-skills/
cp "$src/scripts/signoff-gate.sh" scripts/
printf 'review-tests\n' > .review-skills/required

hooks=$(git rev-parse --git-path hooks)
if [ -e "$hooks/pre-push" ]; then
  echo "a pre-push hook is already here: add a line running"
  echo "sh scripts/signoff-gate.sh to $hooks/pre-push"
else
  printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' > "$hooks/pre-push"
  chmod +x "$hooks/pre-push"
fi

git add -- .review-skills scripts
git commit -m "require an independent test review"
```

Push once and read the refusal. Then add the reviews you want by
copying more criteria and naming them in `.review-skills/required`.

A note lives on the machine that wrote it until someone pushes it:

```sh
git push origin refs/notes/reviews
```

Push that ref before the branch. A gate on the far side reads the note
only if the note arrived first.

## The six reviews

Each is a markdown file stating what one reviewer checks and what fails
a change. Copy the ones you want.

| Review | Checks |
|---|---|
| `review-tests` | Coverage against the change's goal, and a mutation per new guard |
| `review-docs` | Every prose surface, against the code and against itself |
| `review-code` | Conventions the repository already follows, and named smells |
| `review-deps` | Consensus libraries, advisories, licences, reinvented wheels |
| `review-usability` | The tool run cold, and what a calling program sees |
| `review-security` | Committed secrets, input reaching a sink, unsafe trust |

They are specific about method. `review-tests` does not ask whether
tests exist:

> Remove a guard, run the suite, and name the test that fails. A guard
> no test kills is untested, whatever the coverage report says.

`skills/signoff-driver/SKILL.md` states the procedure a reviewer
follows: how to spawn one agent per review, what to give it, and how to
write the note.

## Why, and why not

Use it if you have agents writing changes and want a check the author
cannot perform on itself. The reviews run with no access to the writing
agent's reasoning, so a mistake it cannot see is one another reader can.

Do not use it if you want enforcement you cannot walk around. A
pre-push hook is client-side: `git push --no-verify` skips it, and a
fresh clone has no hook until someone installs one. Put a required
status check on the branch if the enforcement has to hold.

It gates a push, not a merge. `git push` moves a branch and leaves the
notes behind, so the review record travels only when someone pushes
`refs/notes/reviews` too. A squash or a rebase writes a new commit, and
no note names it.

The reviewer is a language model. It reads the criteria and reports
what it found, and it can be wrong in both directions.

## Traps

Without the executable bit git ignores the hook, prints a hint, and the
push goes through unreviewed. `chmod +x` is the step that gets dropped.

`git rev-parse --git-path hooks` resolves the hooks directory, which is
not `.git/hooks` in a linked worktree.

`.review-skills/required` names the reviews and `.review-skills/` holds
their criteria. The gate refuses when the two disagree, so dropping a
review takes two edits and a reviewer sees both in the diff.

Copying by hand leaves no record of which version a repository holds.

## This repository is gated by its own reviews

A change to a criterion is reviewed by the criteria it changes. The six
reviews ran against this repository seventeen times before it was
published, and found, among others: a gate that accepted a note
carrying a FAIL, an empty file counting as review criteria, and a
documented install that produced a hook git ignores.

## License

MIT. Use it, change it, ship it. See [LICENSE](LICENSE).
