#!/bin/sh
# The gate's own tests. Each guard is checked against the case it
# refuses, and each refusal is checked by its message, so a guard that
# a later branch shadows cannot pass unnoticed.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir -p lib/review-tests lib/review-docs

SIGNOFF_GATE_LIB=1
export SIGNOFF_GATE_LIB
. "$here/scripts/signoff-gate.sh"

SHA=4f1c2ab7c0de1234567890abcdef1234567890ab
pass=0
fail=0

check() {
  name=$1
  want=$2
  needle=$3
  note=$4
  out=$(check_signoffs "$note" "$SHA" lib 2>&1) && got=0 || got=1
  if [ "$got" != "$want" ]; then
    fail=$((fail + 1))
    echo "  FAIL $name (exit $got, wanted $want): $out" >&2
    return 0
  fi
  if [ -n "$needle" ] && ! printf '%s' "$out" | grep -q "$needle"; then
    fail=$((fail + 1))
    echo "  FAIL $name (the message does not name the cause): $out" >&2
    return 0
  fi
  pass=$((pass + 1))
  echo "  ok   $name"
}

GOOD="signoff[review-tests] PASS $SHA mutation applied, walk_up went red
signoff[review-docs] PASS $SHA swept every prose surface"

check "a complete note passes" 0 "" "$GOOD"
check "a missing sign-off refuses, and names the skill" 1 "no PASS sign-off for review-docs" \
  "signoff[review-tests] PASS $SHA fine"
check "a FAIL line refuses beside a full set" 1 "carries a FAIL" "$GOOD
signoff[review-code] FAIL $SHA blocking: a defect"
check "a FAIL whose skill name holds a digit refuses" 1 "carries a FAIL" "$GOOD
signoff[review-a11y] FAIL $SHA blocking: a defect"
check "a sign-off naming another commit refuses" 1 "the pushed tip is" \
  "signoff[review-tests] PASS deadbee1111111111111111111111111111111111 x
signoff[review-docs] PASS $SHA y"
check "a short sha naming this commit passes" 0 "" \
  "signoff[review-tests] PASS 4f1c2ab x
signoff[review-docs] PASS 4f1c2ab y"
check "a sha too short to identify a commit refuses" 1 "too short" \
  "signoff[review-tests] PASS 4f1c x
signoff[review-docs] PASS 4f1c y"
check "two lines for one skill refuse" 1 "one review, one line" "$GOOD
signoff[review-tests] PASS $SHA again"
check "a sign-off with no evidence refuses" 1 "carries no evidence" \
  "signoff[review-tests] PASS $SHA
signoff[review-docs] PASS $SHA y"
check "prose quoting the contract does not pass" 1 "no PASS sign-off for review-tests" \
  "the skill says to write signoff[review-tests] PASS $SHA evidence
signoff[review-docs] PASS $SHA y"

mkdir -p lib/review-a11y
check "a skill whose name holds a digit is required too" 1 "no PASS sign-off for review-a11y" "$GOOD"
rm -rf lib/review-a11y lib/review-docs lib/review-tests
check "an empty library refuses rather than checking nothing" 1 "checks nothing" "$GOOD"

echo "signoff-gate: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
