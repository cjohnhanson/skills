#!/bin/sh
# The documented install must match the install this test runs, and
# that install must produce a hook git honors.
#
# The install script below is the trusted copy. The test compares the
# README's install block against it and refuses any difference, then
# runs this copy. Nothing extracted from a document is ever executed:
# an earlier version ran the README's lines through a shell and needed
# an allowlist to bound them, the allowlist bounded a line's first word
# only, and the suite written to defend the allowlist could not tell a
# working guard from a missing one. Comparing text removes the hazard
# rather than guarding it.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# The install, verbatim as README.md must document it.
cat > "$work/expected" <<'INSTALL'
mkdir -p .review-skills scripts
cp -r /path/to/skills/skills/review-tests .review-skills/
cp /path/to/skills/scripts/signoff-gate.sh scripts/
printf 'review-tests\n' > .review-skills/required
git add -- .review-skills scripts
git commit -m "require an independent test review"
printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' > .git/hooks/pre-push
chmod +x .git/hooks/pre-push
git push origin main
INSTALL

# Take the install block verbatim, between its fences. An earlier
# version matched indented lines, and that heuristic missed a step
# indented differently, indented with a tab, or written in a fenced
# block. Reading between fences compares the block a reader copies.
awk '
  /^## Use these skills/ { inside = 1; next }
  /^## / { inside = 0 }
  inside && /^```/ { infence = !infence; next }
  inside && infence { print }
' "$here/README.md" > "$work/documented"

# Nothing else in that section may look like a command. A step written
# outside the block is read as an instruction and compared by nothing,
# which is how a documented "rm -f .git/hooks/pre-push" would pass.
stray=$(awk '
  /^## Use these skills/ { inside = 1; next }
  /^## / { inside = 0 }
  inside && /^```/ { infence = !infence; next }
  inside && infence { next }
  inside && /^[ \t]+[^ \t]/ { print }
' "$here/README.md")
if [ -n "$stray" ]; then
  echo "readme-install: the install section holds a command outside its block:" >&2
  printf '%s\n' "$stray" >&2
  echo "  Every step belongs in the block this test compares." >&2
  exit 1
fi

if ! diff -u "$work/expected" "$work/documented" > "$work/diff"; then
  echo "readme-install: README.md documents a different install." >&2
  echo "  Left is what this test runs, right is what the README says." >&2
  cat "$work/diff" >&2
  echo "  Change both together, so the documentation and the test cannot drift." >&2
  exit 1
fi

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

# Run the trusted copy, with this checkout as the source path. The
# final documented step is a push, shown so a reader watches the gate
# refuse; it is the assertion below rather than part of the install.
sed "s#/path/to/skills#$here#g" ../expected | grep -v '^git push' > run.sh
sh run.sh >/dev/null

[ -x .git/hooks/pre-push ] || { echo "readme-install: the hook is not executable" >&2; exit 1; }

if git push -q origin main 2>/dev/null; then
  echo "readme-install: an unreviewed push was accepted" >&2
  exit 1
fi

sha=$(git rev-parse HEAD)
git notes --ref=reviews add -m "signoff[review-tests] PASS $sha mutated a guard and a test went red" HEAD
git push -q origin refs/notes/reviews >/dev/null 2>&1 || true
git push -q origin main || { echo "readme-install: a reviewed push was refused" >&2; exit 1; }

git -C ../remote.git rev-parse main >/dev/null || {
  echo "readme-install: the remote holds no main" >&2
  exit 1
}
echo "readme-install: the documented install refuses an unreviewed push and accepts a reviewed one"
