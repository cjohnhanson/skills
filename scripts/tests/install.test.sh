#!/bin/sh
# The install must produce a gate that runs.
#
# It builds a repository, installs, and pushes to a bare remote: an
# unreviewed push must be refused and a reviewed one must land. The
# executable bit is what this exists to catch, because git ignores a
# hook without it and prints only a hint.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

pass=0
fail=0
note() {
  if [ "$2" = 0 ]; then pass=$((pass + 1)); echo "  ok   $1"
  else fail=$((fail + 1)); echo "  FAIL $1" >&2; fi
}

# Run the install in a scratch repository and require a refusal that
# names its cause. Reading the exit status alone passed a case whose
# guard was deleted, because a later step failed on the same input.
refuses() {
  name=$1
  needle=$2
  shift 2
  out=$(sh "$here/scripts/install.sh" "$@" 2>&1) && got=0 || got=1
  if [ "$got" = 0 ]; then
    fail=$((fail + 1))
    echo "  FAIL $name (the install was accepted)" >&2
  elif ! printf '%s' "$out" | grep -q "$needle"; then
    fail=$((fail + 1))
    echo "  FAIL $name (refused for another reason: $out)" >&2
  else
    pass=$((pass + 1))
    echo "  ok   $name"
  fi
}

cd "$work"
git init -q -b main repo
git init -q --bare remote.git
cd repo
git config user.email t@e
git config user.name t
git remote add origin ../remote.git
echo work > app.txt
git add -- app.txt
git commit -q -m "a change to review"

sh "$here/scripts/install.sh" "$here" review-tests >/dev/null
git add -- .review-skills scripts
git commit -q -m "require an independent test review"

[ -x .git/hooks/pre-push ] && note "the hook is executable" 0 || note "the hook is executable" 1

git push -q origin main 2>/dev/null && note "an unreviewed push is refused" 1 || note "an unreviewed push is refused" 0

sha=$(git rev-parse HEAD)
git notes --ref=reviews add -m "signoff[review-tests] PASS $sha mutated a guard and a test went red" HEAD
git push -q origin refs/notes/reviews >/dev/null 2>&1 || true
git push -q origin main 2>/dev/null && note "a reviewed push lands" 0 || note "a reviewed push lands" 1
git -C ../remote.git rev-parse main >/dev/null 2>&1 && note "the remote holds the commit" 0 || note "the remote holds the commit" 1

# Refusals, each in its own repository, each naming its cause.
cd "$work"
rm -rf bad && git init -q -b main bad && cd bad
refuses "an unknown review refuses" "holds no skill named" "$here" review-tests-nope
refuses "a name outside the class refuses" "not a legal review name" "$here" review-a.b
refuses "a name without the prefix refuses" "not a review name" "$here" usability
refuses "a traversing name refuses" "not a legal review name" "$here" "review-tests/../review-docs"
refuses "no review named refuses" "usage" "$here"

cd "$work"
rm -rf notrepo && mkdir notrepo && cd notrepo
refuses "a directory that is not a repository refuses" "root of a git repository" "$here" review-tests

cd "$work"
rm -rf nosource && git init -q -b main nosource && cd nosource
refuses "a source holding no skills refuses" "holds no skills directory" "$work" review-tests

# An existing hook is a control the author chose.
cd "$work"
rm -rf hooked && git init -q -b main hooked && cd hooked
printf '#!/bin/sh\necho mine\n' > .git/hooks/pre-push
chmod +x .git/hooks/pre-push
refuses "an existing hook stops the install" "already exists" "$here" review-tests
grep -q 'echo mine' .git/hooks/pre-push && note "the existing hook survives" 0 || note "the existing hook survives" 1

# Two reviews, and a re-install over a stale copy.
cd "$work"
rm -rf multi && git init -q -b main multi && cd multi
sh "$here/scripts/install.sh" "$here" review-tests review-docs >/dev/null
[ "$(wc -l < .review-skills/required | tr -d ' ')" = 2 ] &&
  note "two reviews are both required" 0 || note "two reviews are both required" 1
[ -f .review-skills/review-docs/SKILL.md ] &&
  note "two reviews are both copied" 0 || note "two reviews are both copied" 1
touch .review-skills/review-tests/STALE.md
sh "$here/scripts/install.sh" "$here" review-tests review-docs >/dev/null
[ -f .review-skills/review-tests/STALE.md ] &&
  note "a re-install replaces a stale copy" 1 || note "a re-install replaces a stale copy" 0

echo "install: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
