# Working in this repository

This repository holds agent skills. A skill is a directory that holds a
SKILL.md: frontmatter with a name and a one-line description, then a
body of instructions.

## Rules

The frontmatter name must equal the directory name. The agent skills
specification, at https://agentskills.io/specification, makes that rule
load-bearing: a consumer finds a skill by its directory.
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

A commit needs valid skills. A push needs a git note on the pushed
commit, carrying one PASS line for every name in `skills/required`.

This repository is the source of the criteria, so it keeps them in
`skills/` and points the gate there. A consuming repository holds
copies in `.review-skills/`, which is the gate's default.

The gate reads the pushed commit, not the working tree. A library or a
policy that is not committed does not count. `skills/signoff-driver/SKILL.md` states how to
produce that note.

Both gates run the tests under `scripts/tests/`. The sign-off gate is
`scripts/signoff-gate.sh`, and `scripts/tests/signoff-gate.test.sh`
runs it as a program, against a real repository with real notes and
real commits. Its ref loop and its exemptions are covered as well as
its checks.

A guard is covered when deleting it turns a test red. Run the deletion
before claiming it. Seven rounds of review found guards that no test
killed, each time after a commit message said otherwise. One was a
suite written to defend a guard that passed whether the guard was
there or not. Three were a rule matching a line shape, where the shape
outside the rule was the defect.

Those three shared a cause worth naming. Documentation said how to
install the gate, a review found the documented steps wrong, and the
answer was a test that parsed the documentation. Every round then
found another markdown shape that parser missed. The answer after that
was a program that performed the steps, and a review round spent
itself on the program instead of the gate.

Both were deleted. README.md carries the steps, and a test sets the
gate up the same way and checks that an unreviewed push is refused.
Answer a documentation defect with better documentation and a test of
the behavior, not with a program that stands in for the reader.

A test that builds a fixture must check the fixture reaches the code
under test. Every case in that suite failed an earlier check and never
reached the guard at all. `scripts/merge-gate.sh`
and `scripts/commit-gate.sh` have no tests of their own; they wrap the
covered scripts.

Install both hooks in a fresh clone. The commit gate runs the tests,
and the push gate adds the sign-off check. This repository uses
[gaff](https://github.com/cjohnhanson/gaff), and plain hooks work as
well.
`git rev-parse` resolves the hooks directory, which is not
`.git/hooks` in a linked worktree:

    hooks=$(git rev-parse --git-path hooks)
    for h in pre-commit pre-push; do
      [ -e "$hooks/$h" ] && { echo "$h exists, compose it by hand"; continue; }
      case $h in
        pre-commit) g=commit-gate ;;
        pre-push) g=merge-gate ;;
      esac
      printf '#!/bin/sh\nexec sh scripts/%s.sh\n' "$g" > "$hooks/$h"
      chmod +x "$hooks/$h"
    done

Composing a pre-push hook by hand needs care. Git sends the ref list on
stdin, and one reader spends it, so an appended line reads an empty list
and passes. README.md carries the wrapper that works.

Push `refs/notes/reviews` before the branch. `git push` moves a branch
alone, and a note that arrives second is not there when the far side
reads it.
