# skills

Agent skills, published to the skills.sh ecosystem.

Two directories hold two kinds of skill.

`skills/` holds general-purpose skills. Six of them are review
criteria, one for each independent check a change must pass: tests,
documentation, code, dependencies, usability, and security. The
seventh, `signoff-driver`, states how to run those reviews and how to
record the result.

`ecosystem/` is reserved for skills that teach a person or an agent to
use this author's tools: tisket, zettel, almanac, gaff, missouri, and
mdstore. It holds none yet. Each tool ships its own prime text and
bundled documentation today, and a skill here must earn its place
against those rather than repeat them.

## The review standard

A change merges when every required check passes, and each check runs
in its own agent with no context from the agent that wrote the change.
The reviewer emits one line:

    signoff[<skill-name>] PASS <tip-sha> <evidence in one sentence>

A repository records those lines in a git note on the pushed tip. Its
merge gate refuses a push whose note is short a line, carries a FAIL
line, names another commit, holds two lines for one review, or holds no
evidence. Each sign-off starts at the start of a line.

`skills/signoff-driver/SKILL.md` states the whole procedure.

## Use these skills

From the root of the repository you want gated, copy the gate and the
criteria you want, name them, and wire the hook:

```sh
mkdir -p .review-skills scripts
cp -r /path/to/skills/skills/review-tests .review-skills/
cp -r /path/to/skills/skills/signoff-driver .review-skills/
cp /path/to/skills/scripts/signoff-gate.sh scripts/
printf 'review-tests\n' > .review-skills/required
hooks=$(git rev-parse --git-path hooks)
printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' > "$hooks/pre-push"
chmod +x "$hooks/pre-push"
```

The last line matters. Without the executable bit git ignores the
hook, prints a hint, and the push goes through unreviewed.

`git rev-parse` resolves the hooks directory, which is not
`.git/hooks` in a linked worktree.

Copy `signoff-driver` as well as the criteria. Every criterion tells
its reviewer to read it, and a reviewer works inside the gated
repository.

Commit `.review-skills/` and `scripts/`. The gate reads them from the
commit being pushed, so an edit in the working tree decides nothing.

Push once to watch it refuse. The gate needs a POSIX shell, git, and
`mktemp`.

`.review-skills/required` names the checks, one to a line, and
`.review-skills/` holds their criteria. The gate refuses when the two
disagree, so dropping a check takes two edits and a reviewer sees both
in the diff.

If the repository already runs a pre-push hook, add the gate's line to
it rather than replacing it.

### Keeping copies current

Copying by hand leaves no record of which version a repository holds.
The author's own repositories use `almanac`, an unpublished tool that
records each skill's commit and hash, and `gaff`, which installs the
hook. Neither is required: a copy and a hook script are enough.

## This repository holds itself to the standard

The commit gate validates every skill against the spec. The merge gate
runs the same sign-off check that a consuming repository runs. A change
to a criterion is reviewed by the criteria it changes.
