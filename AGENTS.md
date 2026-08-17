# Working in this repository

This repository holds agent skills. A skill is a directory that holds a
SKILL.md: frontmatter with a name and a one-line description, then a
body of instructions.

## Rules

The frontmatter name must equal the directory name. The spec makes that
rule load-bearing, because a consumer finds a skill by its directory.
`scripts/validate-skills.sh` enforces it, and the commit gate runs it.

A skill directory named `review-*` is an independent review check. The
merge gate reads that prefix, so do not use it for anything else. The
procedure skill is `signoff-driver`.

`skills/` holds general-purpose skills. `ecosystem/` is reserved for
skills about this author's tools, and holds none yet. The validator
checks both directories, so an empty one costs nothing.

All prose follows ASD-STE100. An instruction holds at most 20 words,
and a description holds at most 25. Use the active voice, the simple
present, and one term for one concept.

## Gates

A commit needs valid skills. A push needs a git note on the tip that
carries one PASS line for every skill in the `reviews:` block of
`.gaff/gaff.yml`. `skills/signoff-driver/SKILL.md` states how to
produce that note.

Install the hooks in a fresh clone:

    gaff init --git
