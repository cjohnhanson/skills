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
check() {
  want=$2
  sh validate-skills.sh >/dev/null 2>&1 && got=0 || got=1
  if [ "$got" = "$want" ]; then
    pass=$((pass + 1))
    echo "  ok   $1"
  else
    fail=$((fail + 1))
    echo "  FAIL $1 (exit $got, wanted $want)" >&2
  fi
  rm -rf skills
  mkdir -p skills
}

mk good good "A real description."
check "a valid skill passes" 0
mk Bad Bad d
check "an uppercase name refuses" 1
mk a--b a--b d
check "consecutive hyphens refuse" 1
mk -lead -lead d
check "a leading hyphen refuses" 1
mk trail- trail- d
check "a trailing hyphen refuses" 1
mk mismatch other d
check "a name that is not the directory refuses" 1
mk nodesc nodesc ""
check "an empty description refuses" 1
long=$(printf 'a%.0s' $(seq 1 70))
mk "$long" "$long" d
check "a name past 64 characters refuses" 1
mk toolong toolong "$(printf 'x%.0s' $(seq 1 1100))"
check "a description past 1024 characters refuses" 1
mkdir -p skills/nofile
check "a directory with no SKILL.md refuses" 1
mkdir -p skills/big
{ printf -- '---\nname: big\ndescription: d\n---\n'; seq 1 520; } > skills/big/SKILL.md
check "a file past 500 lines refuses" 1
mkdir -p skills/folded
printf -- '---\nname: folded\ndescription: >\n  A folded description over\n  two lines.\n---\n\nbody\n' > skills/folded/SKILL.md
check "a folded description passes" 0
mkdir -p skills/foldempty
printf -- '---\nname: foldempty\ndescription: >\n---\n\nbody\n' > skills/foldempty/SKILL.md
check "an empty folded description refuses" 1

echo "validate-skills: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
