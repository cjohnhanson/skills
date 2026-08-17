# Contributing

## Add a skill

1. Create a directory under `skills/` or `ecosystem/`.
2. Write a SKILL.md. Open it with frontmatter that holds a `name` and a
   `description`. The name must equal the directory name.
3. Run `sh scripts/validate-skills.sh`, then every test under
   `scripts/tests/`. Both gates run them, so a red test blocks a
   commit. They need a POSIX shell, git, and `mktemp`, and nothing
   else.
4. Commit. The commit gate runs the validator again.

## Change a review criterion

A criterion is a standard every consuming repository enforces, so a
change to one changes what all of them demand. State in the
commit message which check changes and why.

A consuming repository records each skill's commit. A change reaches
it when it re-copies with `almanac add`, and that is reviewed like any
other change.

## Push a change

Run the required reviews first. `skills/signoff-driver/SKILL.md` states
the procedure: one fresh agent for each check, one note that holds
every sign-off line, the notes ref pushed before the branch.
