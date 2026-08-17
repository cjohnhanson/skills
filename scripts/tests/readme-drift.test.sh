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
  cp -r "$here/scripts" "$work/tree/"
  cp "$here/README.md" "$work/tree/"
  if ! grep -qF -- "$old" "$work/tree/README.md"; then
    fail=$((fail + 1))
    echo "  FAIL $name (the README no longer holds the line this case edits)" >&2
    return 0
  fi
  awk -v old="$old" -v new="$new" '
    index($0, old) && !done { if (new != "") print new; done = 1; next }
    { print }
  ' "$here/README.md" > "$work/tree/README.md"
  rm -f "$work/CANARY"
  if (cd "$work/tree" && sh scripts/tests/readme-install.test.sh >/dev/null 2>&1); then
    fail=$((fail + 1))
    echo "  FAIL $name (the drifted README was accepted)" >&2
  elif [ -e "$work/CANARY" ]; then
    fail=$((fail + 1))
    echo "  FAIL $name (refused, and the added line had already run)" >&2
  else
    pass=$((pass + 1))
    echo "  ok   $name"
  fi
}

check "a dropped step refuses" "    chmod +x .git/hooks/pre-push" ""
check "a reordered step refuses" "    mkdir -p .review-skills scripts" "    git add -- .review-skills scripts"
check "a composed line refuses" "    chmod +x .git/hooks/pre-push" "    chmod +x .git/hooks/pre-push; touch $work/CANARY"
check "a git alias refuses" "    chmod +x .git/hooks/pre-push" "    git -c alias.z=!touch $work/CANARY z"
check "a foreign verb refuses" "    chmod +x .git/hooks/pre-push" "    touch $work/CANARY"
check "a changed argument refuses" "    printf 'review-tests\\n' > .review-skills/required" "    printf 'review-other\\n' > .review-skills/required"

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
