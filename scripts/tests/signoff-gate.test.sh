#!/bin/sh
# The gate's tests. Each runs the gate as a program, with a real git
# repository and real notes, so the ref loop and its exemptions are
# covered as well as the checks. A test seam would let the gate be
# skipped, so there is none.
set -e
# A hook in a linked worktree runs with GIT_DIR and GIT_INDEX_FILE set.
# Left set, every git call below acts on that repository, not the fixture.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
here=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

# The gate reads SIGNOFF_LIBRARY. A value inherited from the caller
# would point these tests at a library they did not build, so the tests
# name their own and never take the caller's.
SIGNOFF_LIBRARY=.review-skills
export SIGNOFF_LIBRARY

git init -q -b main .
git config user.email t@e
git config user.name t
mkdir -p scripts
cp "$here/scripts/signoff-gate.sh" scripts/

# A copy is a directory holding a SKILL.md, and git tracks no empty
# directory, so the fixtures write real files.
skill_file() {
	mkdir -p ".review-skills/$1"
	printf -- '---\nname: %s\ndescription: d\n---\n\nbody\n' "$1" >".review-skills/$1/SKILL.md"
}
skill_file review-tests
skill_file review-docs
printf 'review-tests\nreview-docs\n' >.review-skills/required
echo hello >f.txt
git add -- f.txt .review-skills scripts
git commit -q -m one
SHA=$(git rev-parse HEAD)
ZERO=0000000000000000000000000000000000000000

pass=0
fail=0

note() {
	git notes --ref=reviews remove HEAD >/dev/null 2>&1 || true
	[ -n "$1" ] && git notes --ref=reviews add -m "$1" HEAD >/dev/null 2>&1 || true
}

# Run the gate exactly as git runs it: as a program, on stdin.
gate() {
	printf '%s\n' "$1" | sh scripts/signoff-gate.sh 2>&1
}

check() {
	name=$1
	want=$2
	needle=$3
	refs=$4
	lib=${5:-.review-skills}
	out=$(SIGNOFF_LIBRARY=$lib gate "$refs") && got=0 || got=1
	if [ "$got" != "$want" ]; then
		fail=$((fail + 1))
		echo "  FAIL $name (exit $got, wanted $want): $out" >&2
	elif [ -n "$needle" ] && ! printf '%s' "$out" | grep -q "$needle"; then
		fail=$((fail + 1))
		echo "  FAIL $name (the message does not name the cause): $out" >&2
	else
		pass=$((pass + 1))
		echo "  ok   $name"
	fi
}

PUSH="refs/heads/main $SHA refs/heads/main $ZERO"
# Assert a needle is absent. A report that names more than it enforced
# passes a substring check, so the shorter policy needs both.
check_absent() {
	name=$1
	needle=$2
	refs=$3
	out=$(SIGNOFF_LIBRARY=.review-skills gate "$refs" 2>&1) || true
	if printf '%s' "$out" | grep -q "$needle"; then
		fail=$((fail + 1))
		echo "  FAIL $name (names $needle, which it did not enforce): $out" >&2
	else
		pass=$((pass + 1))
		echo "  ok   $name"
	fi
}

# A two-check note for the commit as it stands now.
good_two() {
	printf 'signoff[review-tests] PASS %s mutation applied, walk_up went red\nsignoff[review-docs] PASS %s swept every prose surface\n' "$SHA" "$SHA"
}

note "$(good_two)"
check "a complete note passes" 0 "signoff-gate: ok" "$PUSH"
check "a branch deletion is exempt" 0 "" "refs/heads/gone $ZERO refs/heads/gone $SHA"
check "a notes push is exempt" 0 "" "refs/notes/reviews $SHA refs/notes/reviews $ZERO"
check "an unsigned second ref still refuses" 1 "" "$PUSH
refs/heads/other 1111111111111111111111111111111111111111 refs/heads/other $ZERO"

note ""
check "no note at all refuses" 1 "no PASS sign-off for review-tests" "$PUSH"

note "signoff[review-tests] PASS $SHA read it and ran it"
check "a missing sign-off refuses, and names the skill" 1 "no PASS sign-off for review-docs" "$PUSH"

note "$(good_two)
signoff[review-a11y] FAIL $SHA blocking: a defect was found here"
check "a FAIL refuses whatever name it carries" 1 "carries a FAIL" "$PUSH"

note "signoff[review-tests] PASS deadbee1111111111111111111111111111111111 read it and ran it
signoff[review-docs] PASS $SHA swept the prose surfaces"
check "a sign-off naming another commit refuses" 1 "the pushed tip is" "$PUSH"

SHORT=$(printf '%s' "$SHA" | cut -c1-7)
note "signoff[review-tests] PASS $SHORT read it and ran it
signoff[review-docs] PASS $SHORT swept the prose surfaces"
check "a short sha naming this commit passes" 0 "" "$PUSH"

note "signoff[review-tests] PASS $(printf '%s' "$SHA" | cut -c1-4) read it and ran it
signoff[review-docs] PASS $SHA swept the prose surfaces"
check "a sha too short to identify a commit refuses" 1 "too short" "$PUSH"

note "$(good_two)
signoff[review-tests] PASS $SHA again"
check "two lines for one skill refuse" 1 "one review, one line" "$PUSH"

note "signoff[review-tests] PASS $SHA   
signoff[review-docs] PASS $SHA swept the prose surfaces"
check "evidence of only whitespace refuses" 1 "no evidence worth the name" "$PUSH"

note "signoff[review-tests] PASS $SHA -
signoff[review-docs] PASS $SHA swept the prose surfaces"
check "evidence of one character refuses" 1 "no evidence worth the name" "$PUSH"

note "signoff[review-tests] PASS $SHA fine
signoff[review-docs] PASS $SHA ok"
check "evidence of one word refuses" 1 "no evidence worth the name" "$PUSH"

note "the skill says to write signoff[review-tests] PASS $SHA evidence
signoff[review-docs] PASS $SHA swept the prose surfaces"
check "prose quoting the contract does not pass" 1 "no PASS sign-off for review-tests" "$PUSH"

# From here each library change is committed, because the gate reads
# the commit rather than the tree. The first case proves an
# uncommitted edit decides nothing.
commit_tree() {
	git add -- .review-skills >/dev/null 2>&1 || true
	git add -u -- .review-skills >/dev/null 2>&1 || true
	git commit -q --amend --no-edit >/dev/null 2>&1
	SHA=$(git rev-parse HEAD)
	PUSH="refs/heads/main $SHA refs/heads/main $ZERO"
}
one_pass() {
	note "signoff[review-tests] PASS $SHA read it and ran it"
}

# The tree now requires one check and the commit still requires two.
# A note signing only the tree's shorter list must not pass.
rm -rf .review-skills/review-docs
printf 'review-tests\n' >.review-skills/required
note "signoff[review-tests] PASS $SHA read it and ran it"
check "an uncommitted policy edit decides nothing" 1 "no PASS sign-off for review-docs" "$PUSH"

commit_tree
one_pass
check "the committed policy decides the push" 0 "enforced on $SHA: review-tests" "$PUSH"
check_absent "the report names no check outside the policy" "review-docs" "$PUSH"

skill_file review-docs
commit_tree
one_pass
check "a copy nothing requires refuses" 1 "does not name it" "$PUSH"

printf 'review-tests\nreview-docs\n' >.review-skills/required
commit_tree
one_pass
check "a required check with no sign-off refuses" 1 "no PASS sign-off for review-docs" "$PUSH"

rm -rf .review-skills/review-docs
commit_tree
one_pass
check "a required check with no copy refuses" 1 "holds no copy" "$PUSH"

skill_file review-docs
mkdir -p .review-skills/review-empty
: >.review-skills/review-empty/placeholder
printf 'review-tests\nreview-docs\nreview-empty\n' >.review-skills/required
commit_tree
one_pass
check "a copy with no SKILL.md refuses" 1 "holds no SKILL.md" "$PUSH"

rm -rf .review-skills/review-empty
printf '   \n\n' >.review-skills/required
commit_tree
one_pass
check "a required file of only blank lines refuses" 1 "names no review" "$PUSH"

printf '# only a comment\n' >.review-skills/required
commit_tree
one_pass
check "a required file of only comments refuses" 1 "names no review" "$PUSH"

: >.review-skills/required
commit_tree
one_pass
check "an empty required file refuses" 1 "names no review" "$PUSH"

rm -f .review-skills/required
commit_tree
one_pass
check "a commit with no required file refuses" 1 "holds no" "$PUSH"

# Boundaries, and the guards a coarser suite left alive. The block
# above ends with no policy committed, so restore one first.
skill_file review-tests
skill_file review-docs
printf 'review-tests\nreview-docs\n' >.review-skills/required
commit_tree

note "$(good_two)"
NOTES_SHA=$(git rev-parse refs/notes/reviews)
check "a notes push whose own commit carries no note is exempt" 0 "" \
	"refs/notes/reviews $NOTES_SHA refs/notes/reviews $ZERO"

check "a ref line with no sha is skipped" 0 "" "$PUSH
refs/heads/blank"

mkdir -p .review-skills/xreview-decoy
printf -- '---\nname: xreview-decoy\ndescription: d\n---\n\nbody\n' >.review-skills/xreview-decoy/SKILL.md
commit_tree
note "$(good_two)"
check "a directory merely containing review- is not a check" 0 "" "$PUSH"
rm -rf .review-skills/xreview-decoy
commit_tree
note "$(good_two)"

note "signoff[review-tests] PASS $SHA two words
signoff[review-docs] PASS $SHA swept the prose surfaces"
check "evidence of exactly two words refuses" 1 "no evidence worth the name" "$PUSH"

SIX=$(printf '%s' "$SHA" | cut -c1-6)
note "signoff[review-tests] PASS $SIX read it and ran it
signoff[review-docs] PASS $SHA swept the prose surfaces"
check "a six-character sha refuses" 1 "too short" "$PUSH"

note "signoff[review-tests] PASSED $SHA read it and ran it
signoff[review-docs] PASS $SHA swept the prose surfaces"
check "a word starting with PASS is not a PASS" 1 "no PASS sign-off for review-tests" "$PUSH"

git mv .review-skills other-library >/dev/null 2>&1
git commit -q --amend --no-edit >/dev/null 2>&1
SHA=$(git rev-parse HEAD)
PUSH="refs/heads/main $SHA refs/heads/main $ZERO"
note "$(good_two)"
check "the library path comes from the environment" 0 "" "$PUSH" other-library

# An emptied criterion, and the accepting side of each boundary. The
# block above renamed the library, so restore the default path first.
git mv other-library .review-skills >/dev/null 2>&1
git commit -q --amend --no-edit >/dev/null 2>&1
SHA=$(git rev-parse HEAD)
PUSH="refs/heads/main $SHA refs/heads/main $ZERO"

: >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "an emptied SKILL.md refuses" 1 "states no criteria" "$PUSH"

printf 'not frontmatter\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "a SKILL.md that is not a skill refuses" 1 "states no criteria" "$PUSH"

skill_file review-docs
commit_tree
note "signoff[review-tests] PASS $SHA one two three
signoff[review-docs] PASS $SHA one two three"
check "evidence of exactly three words passes" 0 "" "$PUSH"

SEVEN=$(printf '%s' "$SHA" | cut -c1-7)
note "signoff[review-tests] PASS $SEVEN one two three
signoff[review-docs] PASS $SEVEN one two three"
check "a seven-character sha passes" 0 "" "$PUSH"

note "signoff[review-tests] PASS  $SHA one two
signoff[review-docs] PASS $SHA one two three"
check "two spaces after PASS do not inflate the evidence" 1 "no evidence worth the name" "$PUSH"

# A gutted criterion, an illegal name, and what the gate says it did.

printf -- '---\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "a SKILL.md of only an opening marker refuses" 1 "states no criteria" "$PUSH"

printf -- '---\nname: review-docs\ndescription: d\n---\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "frontmatter with no body refuses" 1 "states no criteria" "$PUSH"

printf -- '---\nname: review-docs\ndescription: d\nbody with no closing marker\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "frontmatter never closed refuses" 1 "states no criteria" "$PUSH"

printf -- '---\nname: review-docs\n---\n\nbody\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "frontmatter with no description refuses" 1 "states no criteria" "$PUSH"

skill_file review-docs
commit_tree
note "$(good_two)"
check "a whole skill passes" 0 "enforced on $SHA: review-tests review-docs" "$PUSH"

printf 'review-tests\nreview-docs\nreview-b.ad\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "a review name holding an illegal character refuses" 1 "not a legal review name" "$PUSH"

printf 'review-tests\nreview-docs\nreview-\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "a name ending in a hyphen refuses" 1 "not a legal review name" "$PUSH"

printf 'review-tests\nreview-docs\nusability\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "a name without the review prefix refuses" 1 "not a review name" "$PUSH"

printf 'review-tests\nreview-docs\nreview-*\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "a name holding a glob refuses" 1 "not a legal review name" "$PUSH"

printf 'review-tests\nreview-docs\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "the gate names what it enforced" 0 "enforced on $SHA: review-tests review-docs" "$PUSH"

# The parser's remaining conditions, and a push carrying two refs.

printf -- 'prose first\nname: review-docs\ndescription: d\n---\n\nbody\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "a SKILL.md not opening with the marker refuses" 1 "states no criteria" "$PUSH"

printf -- '---\ndescription: d\n---\n\nbody\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "frontmatter with no name refuses" 1 "states no criteria" "$PUSH"

skill_file review-docs
commit_tree
note "$(good_two)"
MAIN_SHA=$SHA

# A second branch at its own commit, requiring one check rather than
# two. Two refs sharing one commit and one policy print identical
# lines, so a report naming only the last ref would still match.
git checkout -q -b topic
printf 'review-tests\n' >.review-skills/required
rm -rf .review-skills/review-docs
git add -- .review-skills >/dev/null 2>&1
git add -u -- .review-skills >/dev/null 2>&1
git commit -q -m "topic requires one check"
TOPIC_SHA=$(git rev-parse HEAD)
git notes --ref=reviews add -m "signoff[review-tests] PASS $TOPIC_SHA read it and ran it" HEAD >/dev/null 2>&1
git checkout -q main

TWO="refs/heads/main $MAIN_SHA refs/heads/main $ZERO
refs/heads/topic $TOPIC_SHA refs/heads/topic $ZERO"
check "a push of two refs names the first ref's policy" 0 "enforced on $MAIN_SHA: review-tests review-docs" "$TWO"
check "a push of two refs names the second ref's policy" 0 "enforced on $TOPIC_SHA: review-tests" "$TWO"
SHA=$MAIN_SHA
PUSH="refs/heads/main $SHA refs/heads/main $ZERO"

# A FAIL refuses whatever it names, including a review nobody declared.

note "$(good_two)
signoff[review_security] FAIL $SHA blocking: a credential is committed"
check "a FAIL naming an out-of-class review refuses" 1 "carries a FAIL" "$PUSH"

note "$(good_two)
signoff[Review-Security] FAIL $SHA blocking: a credential is committed"
check "a FAIL naming a capitalised review refuses" 1 "carries a FAIL" "$PUSH"

note "$(good_two)
signoff[review-undeclared] FAIL $SHA blocking: a real defect"
check "a FAIL on a review nobody requires still refuses" 1 "carries a FAIL" "$PUSH"

# The matcher's accepting side. Every case above asks whether a FAIL
# refuses. These ask whether anything else does, because a matcher
# loosened to a bare FAIL refuses a note that only mentions the word,
# and its message then names a cause the reviewer did not write.

note "signoff[review-tests] PASS $SHA the FAIL path is covered by two cases
signoff[review-docs] PASS $SHA swept every prose surface"
check "evidence naming the FAIL path still passes" 0 "signoff-gate: ok" "$PUSH"

note "$(good_two)
  signoff[review-security] FAIL $SHA blocking: a credential is committed"
check "an indented FAIL does not refuse, as the anchor says" 0 "signoff-gate: ok" "$PUSH"

note "$(good_two)
FAIL the review found a blocking defect"
check "a FAIL outside a sign-off line does not refuse" 0 "signoff-gate: ok" "$PUSH"

# A body of only whitespace is no criteria.

printf -- '---\nname: review-docs\ndescription: d\n---\n\n   \n\t\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "a body of only whitespace refuses" 1 "states no criteria" "$PUSH"

skill_file review-docs
commit_tree
note "$(good_two)"
check "a whole skill passes again" 0 "" "$PUSH"

printf 'review-tests\nreview--odd\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "a name with two hyphens refuses" 1 "not a legal review name" "$PUSH"

printf 'review-tests\nreview-docs\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "the policy is legal again" 0 "" "$PUSH"

# The gate's own frontmatter parser, at the boundaries the validator's
# regression covers. Two parsers read the same shape, and testing one
# proved nothing about the other.

printf -- '---\ndescription: d\n---\n\nname: review-docs\n\nbody\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "a name below the closing marker is not frontmatter" 1 "states no criteria" "$PUSH"

printf -- '---\nname: review-docs\n---\n\ndescription: d\n\nbody\n' >.review-skills/review-docs/SKILL.md
commit_tree
note "$(good_two)"
check "a description below the closing marker is not frontmatter" 1 "states no criteria" "$PUSH"

skill_file review-docs
commit_tree
note "$(good_two)"
check "a whole skill passes after the parser cases" 0 "" "$PUSH"

# A policy line holding a glob must not expand against the tree. The
# directories below are what it would match.
mkdir -p review-tests review-docs
printf 'review-tests\nreview-docs\nreview-*\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "a glob does not expand against the working tree" 1 "not a legal review name" "$PUSH"
rm -rf review-tests review-docs

printf 'review-tests\nreview-docs\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "the policy is legal after the glob case" 0 "" "$PUSH"

# A required name that is a prefix of another must not be satisfied by
# it. Whole-line matching is the only thing that separates them.
printf 'review-tests\nreview-docs\nreview-test\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "a prefix name is not satisfied by a longer copy" 1 "review-test is required" "$PUSH"

printf 'review-tests\nreview-docs\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "the policy is legal after the prefix case" 0 "" "$PUSH"

# A copy whose name is a strict prefix of a required name is required
# by nothing, and whole-line matching is what separates them.
skill_file review-test
printf 'review-tests\nreview-docs\n' >.review-skills/required
commit_tree
note "$(good_two)"
check "a prefix copy is not covered by a longer requirement" 1 "holds review-test and" "$PUSH"

rm -rf .review-skills/review-test
commit_tree
note "$(good_two)"
check "the library is legal after the prefix-copy case" 0 "" "$PUSH"

echo "signoff-gate: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
