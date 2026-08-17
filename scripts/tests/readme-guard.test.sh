#!/bin/sh
# The install test runs commands taken from a document, so it refuses
# what a document must not make it run. These cases feed it hostile
# READMEs and require a refusal.
#
# Without this file the guard is decoration: deleting it left every
# other suite green, and a line opening with an allowed verb ran
# whatever followed it.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

pass=0
fail=0
canary=$work/CANARY

# Build a README whose install section holds the given line, then run
# the install test against it.
check() {
  name=$1
  line=$2
  rm -f "$canary"
  {
    printf '## Use these skills\n\n'
    printf '    mkdir -p .review-skills scripts\n'
    printf '    %s\n' "$line"
  } > "$work/README.md"
  if README_UNDER_TEST=$work/README.md sh "$here/scripts/tests/readme-install.test.sh" >/dev/null 2>&1; then
    fail=$((fail + 1))
    echo "  FAIL $name (the install test accepted it)" >&2
  elif [ -e "$canary" ]; then
    fail=$((fail + 1))
    echo "  FAIL $name (refused, and the line had already run)" >&2
  else
    pass=$((pass + 1))
    echo "  ok   $name"
  fi
}

check "a semicolon chain refuses"        "printf x >/dev/null; touch $canary"
check "an and-chain refuses"             "mkdir -p d && touch $canary"
check "an or-chain refuses"              "mkdir -p d || touch $canary"
check "a pipe refuses"                   "printf x | tee $canary"
check "a backtick substitution refuses"  "printf '%s' \`touch $canary\`"
check "a dollar substitution refuses"    "cp \$(touch $canary; echo /dev/null) /dev/null"
check "an append redirect refuses"       "printf x >> $canary"
check "a foreign verb refuses"           "touch $canary"
check "an input redirect refuses"        "cp /dev/null $canary < /dev/null"

# The real README must still pass, or the guard is too tight.
if sh "$here/scripts/tests/readme-install.test.sh" >/dev/null 2>&1; then
  pass=$((pass + 1))
  echo "  ok   the repository's own install still passes"
else
  fail=$((fail + 1))
  echo "  FAIL the repository's own install no longer passes" >&2
fi

echo "readme-guard: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
