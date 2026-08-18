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

# One copy of the whole working tree, because the install test copies
# skills/ out of it. A partial copy made the install test fail before
# it compared anything, and every case then passed on a refusal the
# comparison never produced. The working tree rather than a commit, so
# an edit under review is what gets tested.
mkdir -p "$work/tree"
(cd "$here" && tar cf - --exclude .git .) | (cd "$work/tree" && tar xf -)

# The copy must pass before any case edits it. Without this, a broken
# fixture reads as a refusal and the suite proves nothing, which is how
# two suites in a row proved nothing.
if ! (cd "$work/tree" && sh scripts/tests/readme-install.test.sh >/dev/null 2>&1); then
  echo "readme-drift: the unedited copy already fails, so no case would prove anything" >&2
  exit 1
fi


# Copy the tree, apply one edit to the copy's README, and run the
# copy's install test. Every edit must be refused.
check() {
  name=$1
  old=$2
  new=$3
  # The tree is copied once, below, and each case rewrites its README.
  # Copying per case cost minutes across sixteen cases.
  cp "$here/README.md" "$work/tree/README.md"

  if ! grep -qF -- "$old" "$work/tree/README.md"; then
    fail=$((fail + 1))
    echo "  FAIL $name (the README no longer holds the line this case edits)" >&2
    return 0
  fi
  printf '%s\n' "$old" > "$work/old"
  printf '%s\n' "$new" > "$work/new"
  # Substitute with awk reading both strings from files. Passing them
  # through awk -v expanded a backslash escape, so a case edited
  # nothing; passing them through sed broke on a replacement holding a
  # newline; a python helper made a commit need uv, which no document
  # named. getline processes no escapes and takes any text.
  awk -v oldf="$work/old" -v newf="$work/new" '
    BEGIN {
      getline target < oldf
      while ((getline line < newf) > 0) repl[++n] = line
    }
    index($0, target) && !done {
      for (i = 1; i <= n; i++) print repl[i]
      done = 1
      next
    }
    { print }
  ' "$here/README.md" > "$work/tree/README.md"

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

check "a dropped step refuses" "chmod +x .git/hooks/pre-push" ""
check "a reordered step refuses" "mkdir -p .review-skills scripts" "git add -- .review-skills scripts"
check "a composed line refuses" "chmod +x .git/hooks/pre-push" "chmod +x .git/hooks/pre-push; touch /dev/null"
check "a git alias refuses" "chmod +x .git/hooks/pre-push" "git -c alias.z=!true z"
check "a foreign verb refuses" "chmod +x .git/hooks/pre-push" "touch a-new-file"
check "a changed argument refuses" "printf 'review-tests" "printf 'review-other"
check "an added step refuses" "chmod +x .git/hooks/pre-push" "chmod +x .git/hooks/pre-push
./extra-step.sh"
check "an uppercase step refuses" "chmod +x .git/hooks/pre-push" "chmod +x .git/hooks/pre-push
ENV=1 cp a b"

# A step outside the block is a command a reader runs and the
# comparison never sees. Each of these renders as an instruction.
check "a four-space step outside the block refuses" "The last line is there to be refused." "    rm -f .git/hooks/pre-push"
check "a tab-indented step outside the block refuses" "The last line is there to be refused." "$(printf '\trm -f .git/hooks/pre-push')"
check "a step under a later subsection refuses" "### Keeping copies current" "### Keeping copies current

    rm -f .git/hooks/pre-push"

check "a tilde-fenced step refuses" "The last line is there to be refused." "~~~sh
rm -f .git/hooks/pre-push
~~~"
check "an html pre step refuses" "The last line is there to be refused." "<pre>rm -f .git/hooks/pre-push</pre>"
check "an html code step refuses" "The last line is there to be refused." "<code>rm -f .git/hooks/pre-push</code>"
check "a second backtick block refuses" "The last line is there to be refused." 'The last line is there to be refused.

```sh
rm -f .git/hooks/pre-push
```'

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
