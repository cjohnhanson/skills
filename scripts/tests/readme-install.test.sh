#!/bin/sh
# The documented install, run as written.
#
# The commands come out of README.md rather than out of this file, so a
# step dropped from the documentation turns this test red. An install
# that omits the executable bit is the case this exists for: git then
# ignores the hook, prints a hint, and the push goes through unreviewed.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd)
readme=${README_UNDER_TEST:-$here/README.md}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Take every indented command line from the install section.
awk '
  /^## Use these skills/ { inside = 1; next }
  /^#{2,3} / { inside = 0 }
  inside && /^    [a-z]/ { sub(/^    /, ""); print }
' "$readme" > "$work/install.sh"

if [ ! -s "$work/install.sh" ]; then
  echo "readme-install: no install commands found in $readme" >&2
  exit 1
fi

# The commands come out of a document, and this test runs them. A
# document is not a trust boundary, so only these verbs run: an install
# that needs another one is a change to this list, in a diff a reviewer
# reads.
while IFS= read -r line; do
  [ -z "$line" ] && continue

  # Composition first. A first-word check alone passes `printf x; rm -rf /`,
  # because the line opens with an allowed verb. These characters chain,
  # substitute, or pipe, and none is needed by an install step. A single
  # `>` is allowed: the documented hook install writes a file.
  case $line in
    *';'* | *'&'* | *'|'* | *'`'* | *'$('* | *'<'* | *'>>'* | *$'\n'* )
      echo "readme-install: the install line composes commands:" >&2
      echo "  $line" >&2
      echo "  A step runs one command. Chaining, substitution and piping are refused." >&2
      exit 1
      ;;
  esac

  case $line in
    mkdir\ * | cp\ * | printf\ * | chmod\ * | git\ * ) ;;
    * )
      echo "readme-install: the install runs \"$line\", which is not an allowed step." >&2
      echo "  Allowed: mkdir, cp, printf, chmod, git. Widen this list deliberately." >&2
      exit 1
      ;;
  esac
done < "$work/install.sh"
for needed in 'chmod +x' '.git/hooks/pre-push' 'signoff-gate.sh' 'required'; do
  if ! grep -q -- "$needed" "$work/install.sh"; then
    echo "readme-install: the install never mentions $needed" >&2
    exit 1
  fi
done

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

# The README writes /path/to/skills; this checkout is that path.
# The last documented step is a push, shown so a reader watches the
# gate refuse. Run the install, then take that step as the assertion.
sed "s#/path/to/skills#$here#g" ../install.sh | grep -v '^git push' > run.sh
sh run.sh >/dev/null 2>&1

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
