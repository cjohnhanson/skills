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
merge gate refuses a push whose note is short a line, carries a FAIL,
names another commit, or holds no evidence.

`skills/signoff-driver/SKILL.md` states the whole procedure.

## Use these skills

Copy `skills/signoff-gate.sh` into a repository, and copy the review
criteria you want into `.review-skills/`:

    mkdir -p .review-skills
    cp -r /path/to/skills/skills/review-tests .review-skills/

Call the gate from a pre-push hook:

    #!/bin/sh
    exec sh scripts/signoff-gate.sh

The gate needs nothing but a POSIX shell and git. A directory named
`review-*` in `.review-skills/` is a required check, so the required
set is what the repository carries, and dropping a check is a deletion
a reviewer reads in the diff.

`skills/signoff-driver/SKILL.md` states how to run the reviews and how
to write the note the gate reads.

### Keeping copies current

Copying by hand leaves no record of which version a repository holds.
The author's own repositories use `almanac`, an unpublished tool that
records each skill's commit and hash, and `gaff`, which installs the
hook. Neither is required: a copy and a hook script are enough.

## This repository holds itself to the standard

The commit gate validates every skill against the spec. The merge gate
runs the same sign-off check that a consuming repository runs. A change
to a criterion is reviewed by the criteria it changes.
