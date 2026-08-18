#!/bin/sh
# The gate must refuse an unreviewed push in a repository that holds
# it, and accept a reviewed one.
#
# This sets the gate up the way README.md says to: copy the script,
# copy a criterion, name it in required, write the hook, make the hook
# executable. The executable bit is what this exists to catch, because
# git ignores a hook without it and prints only a hint.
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

mkdir -p .review-skills scripts
cp -r "$here/skills/review-tests" .review-skills/
cp -r "$here/skills/signoff-driver" .review-skills/
cp "$here/scripts/signoff-gate.sh" scripts/
printf 'review-tests\n' > .review-skills/required
hooks=$(git rev-parse --git-path hooks)
printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' > "$hooks/pre-push"
chmod +x "$hooks/pre-push"

echo work > app.txt
git add -- app.txt .review-skills scripts
git commit -q -m "require an independent test review"

git push -q origin main 2>/dev/null &&
  note "an unreviewed push is refused" 1 || note "an unreviewed push is refused" 0

sha=$(git rev-parse HEAD)
git notes --ref=reviews add -m "signoff[review-tests] PASS $sha mutated a guard and a test went red" HEAD
git push -q origin refs/notes/reviews >/dev/null 2>&1 || true
git push -q origin main 2>/dev/null &&
  note "a reviewed push lands" 0 || note "a reviewed push lands" 1
git -C ../remote.git rev-parse main >/dev/null 2>&1 &&
  note "the remote holds the commit" 0 || note "the remote holds the commit" 1

# A hook without the executable bit is the defect that started this.
cd "$work"
rm -rf nobit && git init -q -b main nobit && cd nobit
git config user.email t@e
git config user.name t
git init -q --bare ../nobit-remote.git
git remote add origin ../nobit-remote.git
mkdir -p .review-skills scripts
cp -r "$here/skills/review-tests" .review-skills/
cp -r "$here/skills/signoff-driver" .review-skills/
cp "$here/scripts/signoff-gate.sh" scripts/
printf 'review-tests\n' > .review-skills/required
printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' > .git/hooks/pre-push
echo work > app.txt
git add -- app.txt .review-skills scripts
git commit -q -m "a hook with no executable bit"
git push -q origin main 2>/dev/null &&
  note "a hook with no executable bit does not gate, as git documents" 0 ||
  note "a hook with no executable bit does not gate, as git documents" 1

echo "gate-in-place: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
