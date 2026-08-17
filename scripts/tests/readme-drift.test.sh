#!/bin/sh
# The install test compares README.md against the install it runs. This
# checks that the comparison refuses a drifted document.
#
# It copies the repository to a scratch directory and edits the copy's
# README, so the check under test needs no switch of its own. An
# earlier version passed a path in an environment variable, and a
# caller that exported it turned the check off.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

pass=0
fail=0

# Copy the tree, apply one edit to the copy's README, and run the
# copy's install test. Every edit must be refused.
check() {
  name=$1
  old=$2
  new=$3
  rm -rf "$work/tree"
  mkdir -p "$work/tree"
  # The whole working tree, because the install test copies skills/ out
  # of it. A partial copy made the install test fail before it compared
  # anything, and every case then passed on a refusal the comparison
  # never produced. The working tree rather than a commit, so an edit
  # under review is what gets tested.
  (cd "$here" && tar cf - --exclude .git .) | (cd "$work/tree" && tar xf -)

  # The copy must pass before it is edited. Without this, a broken
  # fixture reads as a refusal and the suite proves nothing, which is
  # how two suites in a row proved nothing. No mutation can kill this
  # check while the harness works: it fires only when the harness is
  # broken, which is the state it exists to report.
  if ! (cd "$work/tree" && sh scripts/tests/readme-install.test.sh >/dev/null 2>&1); then
    fail=$((fail + 1))
    echo "  FAIL $name (the unedited copy already fails, so the case proves nothing)" >&2
    return 0
  fi

  if ! grep -qF -- "$old" "$work/tree/README.md"; then
    fail=$((fail + 1))
    echo "  FAIL $name (the README no longer holds the line this case edits)" >&2
    return 0
  fi
  # Substitute with the shell rather than awk -v, which processes
  # escapes in an assigned value: a case editing a line holding \n
  # never matched, and its README came out unchanged.
  printf '%s\n' "$old" > "$work/old"
  printf '%s\n' "$new" > "$work/new"
  uv run python -c '
import pathlib, sys
readme, oldf, newf, out = sys.argv[1:5]
old = pathlib.Path(oldf).read_text().rstrip("\n")
new = pathlib.Path(newf).read_text().rstrip("\n")
text = pathlib.Path(readme).read_text()
assert text.count(old) == 1, f"the line appears {text.count(old)} times"
pathlib.Path(out).write_text(text.replace(old, new, 1))
' "$here/README.md" "$work/old" "$work/new" "$work/tree/README.md"

  # The edit must have changed the file, or the case tests nothing.
  if cmp -s "$here/README.md" "$work/tree/README.md"; then
    fail=$((fail + 1))
    echo "  FAIL $name (the edit changed nothing)" >&2
    return 0
  fi
  if (cd "$work/tree" && sh scripts/tests/readme-install.test.sh >/dev/null 2>&1); then
    fail=$((fail + 1))
    echo "  FAIL $name (the drifted README was accepted)" >&2
  else
    pass=$((pass + 1))
    echo "  ok   $name"
  fi
}

check "a dropped step refuses" "    chmod +x .git/hooks/pre-push" ""
check "a reordered step refuses" "    mkdir -p .review-skills scripts" "    git add -- .review-skills scripts"
check "a composed line refuses" "    chmod +x .git/hooks/pre-push" "    chmod +x .git/hooks/pre-push; touch $work/UNUSED"
check "a git alias refuses" "    chmod +x .git/hooks/pre-push" "    git -c alias.z=!touch $work/UNUSED z"
check "a foreign verb refuses" "    chmod +x .git/hooks/pre-push" "    touch $work/UNUSED"
check "a changed argument refuses" "    printf 'review-tests\\n' > .review-skills/required" "    printf 'review-other\\n' > .review-skills/required"
check "a step outside the lowercase class refuses" "    chmod +x .git/hooks/pre-push" "    chmod +x .git/hooks/pre-push
    ./extra-step.sh"
check "an uppercase step refuses" "    chmod +x .git/hooks/pre-push" "    chmod +x .git/hooks/pre-push
    ENV=1 cp a b"

# The repository's own README must still pass, or the check is too tight.
if sh "$here/scripts/tests/readme-install.test.sh" >/dev/null 2>&1; then
  pass=$((pass + 1))
  echo "  ok   the repository's own README still passes"
else
  fail=$((fail + 1))
  echo "  FAIL the repository's own README no longer passes" >&2
fi

echo "readme-drift: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
