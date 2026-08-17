---
name: signoff-driver
description: Run the required independent reviews and record the sign-off that the merge gate demands.
---

A merge needs one PASS from every required review skill. Each review
runs in its own fresh agent, and the merge gate reads the record.

## The required set

The `reviews:` block in `.gaff/gaff.yml` names the required skills. The
vendored library holds their bodies. The gate refuses when the two
disagree, so a commit cannot drop a check with one edit.

## Run the reviews

1. Read the required list.
2. Spawn one fresh-context agent for each required skill.
3. Give each agent three things: the vendored SKILL.md body, the diff,
   and the repository paths. Give it nothing from your own thread.
4. Collect the sign-off line that each agent returns.
5. Fix every FAIL.
6. Run every check again against the final tip. A fix changes the diff
   that each reviewer judged, so an earlier PASS no longer holds.

## The sign-off contract

Each reviewer emits exactly one line, at the start of a line:

    signoff[<skill-name>] PASS <tip-sha> <evidence in one sentence>
    signoff[<skill-name>] FAIL <tip-sha> <the defect, named>

A PASS needs every criterion met. If one criterion fails, the verdict
is FAIL. Do not soften a finding. Do not pass a change because it is
small, because it is a prototype, or because the tool is personal.

## Record and push

Write one git note that holds every sign-off line:

    git notes --ref=reviews add -m "<the lines>" <tip-sha>

Push the notes ref before the branch, because the gate workflow fetches
the notes when the run starts:

    git push origin refs/notes/reviews <branch>

Wait for the gate run to pass. Then push the same sha to main.

## What the gate refuses

The gate refuses a note that carries any FAIL line, a sign-off that
names another commit, two lines for one skill, a sign-off with no
evidence, and a required skill with no line.
