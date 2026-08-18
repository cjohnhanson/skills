# Review sign-off _(skills)_

Refuses a git push until a separate agent has reviewed the change and
recorded what it found.

[Install](#get-the-skills) • [The five reviews](#the-five-reviews) • [Why, and why not](#why-and-why-not)

```console
$ git push origin main
signoff-gate: no PASS sign-off for review-tests on aca02f81ad1a04fbabe486ba70ecc3ad26bd5f9a.
  Run the required reviews, then record them on aca02f81ad1a04fbabe486ba70ecc3ad26bd5f9a:
    git notes --ref=reviews add -m 'signoff[<skill>] PASS aca02f81ad1a04fbabe486ba70ecc3ad26bd5f9a <evidence>' aca02f81ad1a04fbabe486ba70ecc3ad26bd5f9a
  One line for each name in .review-skills/required.
  The signoff-driver skill states the whole procedure.
error: failed to push some refs to '../project.git'
```

An agent that reviews its own work approves it. Each review here runs
in a separate agent that sees the change and nothing else. The push
waits until every one has signed off on the exact commit going out.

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
signoff-gate: ok, enforced on aca02f81ad1a04fbabe486ba70ecc3ad26bd5f9a: review-tests
To ../project.git
 * [new branch]      main -> main
```

The hook refuses a note holding a FAIL sign-off, under any review name.
It also refuses a note naming a different commit, holding two lines for
one review, or offering evidence under three words. It reads the
required list and the criteria out of the commit itself, so an edit
sitting in the working tree changes nothing.

It cannot tell a real review from a fabricated note. What it changes is
what an agent acting in good faith does before writing one.

## Get the skills

Install them with the agent-skills CLI:

```sh
npx skills add cjohnhanson/skills
```

Or vendor them with [almanac](https://github.com/cjohnhanson/almanac),
which pins each skill to a commit and a content hash. `init` creates the
library, and `--accept` takes the staged copy:

```sh
almanac init
almanac add github:cjohnhanson/skills \
  --path skills/review-tests --name review-tests --accept
```

Repeat the second command for each review you want. Without `--accept`
almanac stages the copy and stops, so you can read it first.

The skills alone give an agent the criteria. The gate below makes them
mandatory.

## Install the gate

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
  echo "STOP. A pre-push hook is already here, and the gate is NOT"
  echo "installed. Read 'An existing pre-push hook' in the README."
else
  printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' > "$hooks/pre-push"
  chmod +x "$hooks/pre-push"
fi

git add -- .review-skills scripts
git commit -m "require an independent test review"
```

If that printed STOP, the next section finishes the job. Otherwise push
once and read the refusal. Then add the reviews you want by copying
more criteria and naming them in `.review-skills/required`.

### An existing pre-push hook

Do not append a line to it. Git sends the ref list on stdin, and one
reader spends the stream. The gate then sees an empty list, prints
`ok (no ref needed a review)`, and lets the push through. A hook ending
in `exec` never reaches an appended line at all. Both leave a
repository that reports success and gates nothing.

Move the old hook into a script of its own, and keep it executable:

```sh
hooks=$(git rev-parse --git-path hooks)
cp "$hooks/pre-push" scripts/house-lint.sh
chmod +x scripts/house-lint.sh
git add -- scripts/house-lint.sh
```

Then make this the whole content of the hook. It holds the stream and
feeds each reader a copy:

```sh
#!/bin/sh
refs=$(cat)
feed() { [ -n "$refs" ] && printf '%s\n' "$refs"; }
feed | ./scripts/house-lint.sh "$@" || exit $?
feed | sh scripts/signoff-gate.sh "$@" || exit $?
```

The old hook runs as `./scripts/house-lint.sh`, not under `sh`. Its
shebang names its interpreter, and `sh` throws that away. A bash hook
then loses `[[` and exits 0 on a test it meant to fail.

`feed` prints nothing when git sends no refs. A blank line reaches some
hooks as a malformed ref, and git's own sample prints a fatal on it.

Push once and read the refusal.

A note lives on the machine that wrote it until someone pushes it:

```sh
git push origin refs/notes/reviews
```

Push that ref before the branch. A gate on the far side reads the note
only if the note arrived first.

## The five reviews

Each is a markdown file stating what one reviewer checks and what fails
a change.

| Review | Checks |
|---|---|
| `review-tests` | Coverage against the change's goal, and a mutation per new guard |
| `review-docs` | Every prose surface, against the code and against itself |
| `review-code` | Conventions the repository already follows, and named smells |
| `review-deps` | Consensus libraries, advisories, licences, reinvented wheels |
| `review-usability` | The tool run cold, and what a calling program sees |

A change passes the checklist once. One pass, one fix, one re-run. A
third round means the design is wrong rather than the implementation,
so it goes back to whoever asked for the change.

They are specific about method. `review-tests` does not ask whether
tests exist:

> Remove a guard, run the suite, and name the test that fails. A guard
> no test kills is untested, whatever the coverage report says.

`signoff-driver` states the procedure a reviewer follows: how to spawn
one agent per review, what to give it, how to write the note, and when
to stop.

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
Name the commit you copied from in the commit message, or vendor the
skills with [almanac](https://github.com/cjohnhanson/almanac), which
pins each one to a commit.

## This repository is gated by its own reviews

A change to a criterion is reviewed by the criteria it changes. Four of
what those reviews found here:

- a gate that accepted a note carrying a FAIL
- an empty file counting as review criteria
- a documented install producing a hook git ignores
- a documented install producing a hook that reported success and
  gated nothing

The fifth finding was the process. The reviews ran twenty-two times on
one change, because "reviewed and signed off" had been read as "repeat
until clean". `signoff-driver` now bounds it at two rounds.

## License

MIT. Use it, change it, ship it. See [LICENSE](LICENSE).
