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

# Refusals, each in its own repository.
cd "$work"
rm -rf bad && git init -q -b main bad && cd bad
sh "$here/scripts/install.sh" "$here" no-such-review >/dev/null 2>&1 &&
  note "an unknown review refuses" 1 || note "an unknown review refuses" 0

cd "$work"
rm -rf notrepo && mkdir notrepo && cd notrepo
sh "$here/scripts/install.sh" "$here" review-tests >/dev/null 2>&1 &&
  note "a directory that is not a repository refuses" 1 ||
  note "a directory that is not a repository refuses" 0

cd "$work"
rm -rf nosource && git init -q -b main nosource && cd nosource
sh "$here/scripts/install.sh" "$work" review-tests >/dev/null 2>&1 &&
  note "a source holding no skills refuses" 1 || note "a source holding no skills refuses" 0

echo "install: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
