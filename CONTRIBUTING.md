# Contributing

## Add a skill

1. Create a directory under `skills/` or `ecosystem/`.
2. Write a SKILL.md. Open it with frontmatter that holds a `name` and a
   `description`. The name must equal the directory name.
3. Run `sh scripts/validate-skills.sh`.
4. Commit. The commit gate runs the validator again.

## Change a review criterion

A criterion is a standard that six repositories enforce, so a change to
one changes what every consuming repository demands. State in the
commit message which check changes and why.

Consuming repositories pin each skill to a commit. A change reaches
them when each one re-pins with `almanac add`, and that re-pin is
reviewed like any other change.

## Push a change

Run the required reviews first. `skills/signoff-driver/SKILL.md` states
the procedure: one fresh agent for each check, one note that holds
every sign-off line, the notes ref pushed before the branch.
