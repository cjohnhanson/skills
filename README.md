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

Copy them into a repository with `almanac`, a tool that records each
skill's commit and hash so a criterion cannot change under you:

    almanac init --library .review-skills
    almanac add git:https://github.com/cjohnhanson/skills --path skills/review-tests --accept

Then name the required checks in the repository's `.gaff/gaff.yml`:

    reviews:
      - review-tests

Copy `scripts/signoff-gate.sh` into the repository and call it from a
pre-push hook. It reads the required list, checks the record, and
refuses a push that is short one. It is the only file a consuming
repository copies.

`almanac sync --check` reports a vendored skill that drifted from its
pin.

## This repository holds itself to the standard

The commit gate validates every skill against the spec. The merge gate
runs the same sign-off check that a consuming repository runs. A change
to a criterion is reviewed by the criteria it changes.
