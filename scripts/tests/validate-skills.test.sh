#!/bin/sh
# The validator's own tests. Each rule is checked against a violation,
# because a rule that never refuses anything passes every skill.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp "$here/scripts/validate-skills.sh" "$work/"
cd "$work"
mkdir -p skills

mk() {
  mkdir -p "skills/$1"
  printf -- '---\nname: %s\ndescription: %s\n---\n\nbody\n' "$2" "$3" > "skills/$1/SKILL.md"
}
pass=0
fail=0
# Check the exit code and the reason. A test that reads the code alone
# passes when another branch refuses for a different reason, and the
# guard it names can then be deleted unnoticed.
check() {
  name=$1
  want=$2
  needle=$3
  out=$(sh validate-skills.sh 2>&1) && got=0 || got=1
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
  rm -rf skills
  mkdir -p skills
}

mk good good "A real description."
check "a valid skill passes" 0 ""
mk Bad Bad d
check "an uppercase name refuses" 1 "must hold lowercase"
mk a--b a--b d
check "consecutive hyphens refuse" 1 "must hold lowercase"
mk -lead -lead d
check "a leading hyphen refuses" 1 "must hold lowercase"
mk trail- trail- d
check "a trailing hyphen refuses" 1 "must hold lowercase"
mk mismatch other d
check "a name that is not the directory refuses" 1 "and its directory is"
mk nodesc nodesc ""
check "an empty description refuses" 1 "declares no description"
long=$(printf 'a%.0s' $(seq 1 70))
mk "$long" "$long" d
check "a name past 64 characters refuses" 1 "past 64 characters"
mk toolong toolong "$(printf 'x%.0s' $(seq 1 1100))"
check "a description past 1024 characters refuses" 1 "past 1024 characters"
mkdir -p skills/nofile
check "a directory with no SKILL.md refuses" 1 "holds no SKILL.md"
mkdir -p skills/big
{ printf -- '---\nname: big\ndescription: d\n---\n'; seq 1 520; } > skills/big/SKILL.md
check "a file past 500 lines refuses" 1 "runs 5"
mkdir -p skills/folded
printf -- '---\nname: folded\ndescription: >\n  A folded description over\n  two lines.\n---\n\nbody\n' > skills/folded/SKILL.md
check "a folded description passes" 0 ""
mkdir -p skills/foldempty
printf -- '---\nname: foldempty\ndescription: >\n---\n\nbody\n' > skills/foldempty/SKILL.md
check "an empty folded description refuses" 1 "declares no description"

mkdir -p skills/nofm
printf 'name: nofm\ndescription: d\n' > skills/nofm/SKILL.md
check "a file that does not open with frontmatter refuses" 1 "does not open with frontmatter" ""

mkdir -p skills/noname
printf -- '---\ndescription: d\n---\n\nbody\n' > skills/noname/SKILL.md
check "frontmatter with no name refuses" 1 "declares no name" ""

mk wordy wordy "one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty twentyone twentytwo twentythree twentyfour twentyfive twentysix"
check "a description past 25 words refuses" 1 "the description runs" ""

mkdir -p skills/folded2
printf -- '---\nname: folded2\ndescription: >\n  w1 w2 w3 w4 w5 w6 w7 w8 w9 w10 w11 w12 w13 w14 w15 w16 w17 w18 w19 w20 w21 w22 w23 w24\nlicense: MIT\n---\n\nbody\n' > skills/folded2/SKILL.md
check "a folded description stops at the next key" 0 ""

mkdir -p skills/unclosed
printf -- '---\nname: unclosed\ndescription: d\n\nbody line\nname: fake\n' > skills/unclosed/SKILL.md
check "frontmatter that never closes refuses" 1 "never closes" ""

mkdir -p skills/ghost
printf -- '---\n---\n\nname: review-ghost\ndescription: a body line that looks like frontmatter\n\nbody\n' > skills/ghost/SKILL.md
check "empty frontmatter does not read the body as frontmatter" 1 "declares no name" ""

mkdir -p skills/rule
printf -- '---\nname: rule\ndescription: d\n---\n\nbody\n\n---\n\nmore\n' > skills/rule/SKILL.md
check "a horizontal rule in the body does not end the frontmatter" 0 "" ""

echo "validate-skills: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
