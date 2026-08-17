#!/bin/sh
# The gate's tests. Each runs the gate as a program, with a real git
# repository and real notes, so the ref loop and its exemptions are
# covered as well as the checks. A test seam would let the gate be
# skipped, so there is none.
set -e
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
mkdir -p .review-skills/review-tests .review-skills/review-docs scripts
cp "$here/scripts/signoff-gate.sh" scripts/
printf 'review-tests\nreview-docs\n' > .review-skills/required
echo hello > f.txt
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
  out=$(gate "$refs") && got=0 || got=1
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
GOOD="signoff[review-tests] PASS $SHA mutation applied, walk_up went red
signoff[review-docs] PASS $SHA swept every prose surface"

note "$GOOD"
check "a complete note passes" 0 "signoff-gate: ok" "$PUSH"
check "a branch deletion is exempt" 0 "" "refs/heads/gone $ZERO refs/heads/gone $SHA"
check "a notes push is exempt" 0 "" "refs/notes/reviews $SHA refs/notes/reviews $ZERO"
check "an unsigned second ref still refuses" 1 "no PASS sign-off" "$PUSH
refs/heads/other 1111111111111111111111111111111111111111 refs/heads/other $ZERO"

note ""
check "no note at all refuses" 1 "no PASS sign-off for review-tests" "$PUSH"

note "signoff[review-tests] PASS $SHA read it and ran it"
check "a missing sign-off refuses, and names the skill" 1 "no PASS sign-off for review-docs" "$PUSH"

note "$GOOD
signoff[review-a11y] FAIL $SHA blocking: a defect was found here"
check "a FAIL whose name holds a digit refuses" 1 "carries a FAIL" "$PUSH"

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

note "$GOOD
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

note "$GOOD"
rm -rf .review-skills/review-docs
check "a required check with no copy refuses" 1 "holds no copy" "$PUSH"
mkdir -p .review-skills/review-docs

mkdir -p .review-skills/review-extra
check "a copy nothing requires refuses" 1 "does not name it" "$PUSH"
rm -rf .review-skills/review-extra

printf 'review-tests\n' > .review-skills/required
rm -rf .review-skills/review-docs
check "dropping a check needs both edits, and is then honest" 0 "" "$PUSH"
mkdir -p .review-skills/review-docs
printf 'review-tests\nreview-docs\n' > .review-skills/required

: > .review-skills/required
check "an empty required file refuses" 1 "names no review" "$PUSH"
rm -f .review-skills/required
check "a missing required file refuses" 1 "there is no" "$PUSH"

echo "signoff-gate: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
