#!/bin/sh
# The sign-off gate. Copy this file into any repository that requires
# independent reviews, and call it from a pre-push hook.
#
# A push needs one recorded review for each check the repository
# requires. The record is a git note on the pushed commit, under the
# refs/notes/reviews ref. The signoff-driver skill states how to
# produce it.
#
# This script checks a claim. It cannot verify that a review happened.
# What it changes is what a reviewer acting in good faith does before
# writing the note.
#
# It reads only git and a POSIX shell. It has no test seam: its tests
# run it as a program, because a seam that skips the checks is a way to
# turn the gate off.
set -e

LIBRARY=${SIGNOFF_LIBRARY:-.review-skills}

# One legal skill name. A name this gate cannot match is a FAIL nobody
# sees, so this pattern and the validator's must agree.
NAME_CLASS='[a-z0-9][a-z0-9-]*'

fail_out() {
  echo "signoff-gate: $1" >&2
}

# The required set has two sources that must agree. The `required` file
# names the policy. The library holds the criteria a reviewer reads.
# Dropping a check needs an edit to both, and a reader sees both in the
# diff.
#
# Both are read from the commit being pushed, never from the working
# tree. A gate that read the tree would judge a policy that is not in
# the commit, and an uncommitted edit would decide what a push must
# carry.
read_required() {
  sha=$1
  if ! git cat-file -e "$sha:$LIBRARY/required" 2>/dev/null; then
    fail_out "commit $sha holds no $LIBRARY/required file."
    fail_out "  List the reviews a change must pass, one name to a line,"
    fail_out "  and commit it. This gate reads the commit, not the tree."
    return 1
  fi
  required=$(git show "$sha:$LIBRARY/required" 2>/dev/null |
    grep -v '^[[:space:]]*$' | grep -v '^#' || true)
  if [ -z "$required" ]; then
    fail_out "$LIBRARY/required names no review, so this gate would check nothing."
    return 1
  fi

  # A copy is a directory holding a SKILL.md that opens with
  # frontmatter. Existence is not enough: an empty file, or a file
  # holding anything at all, would otherwise pass while a reviewer has
  # no criteria to read.
  present=""
  for entry in $(git ls-tree --name-only "$sha:$LIBRARY" 2>/dev/null | grep "^review-" || true); do
    if ! git cat-file -e "$sha:$LIBRARY/$entry/SKILL.md" 2>/dev/null; then
      fail_out "$LIBRARY/$entry holds no SKILL.md, so no reviewer can read it."
      return 1
    fi
    first=$(git show "$sha:$LIBRARY/$entry/SKILL.md" 2>/dev/null | head -1)
    if [ "$first" != "---" ]; then
      fail_out "$LIBRARY/$entry/SKILL.md states no criteria: it does not open with frontmatter."
      return 1
    fi
    present="$present$entry
"
  done

  for name in $required; do
    if ! printf '%s' "$present" | grep -qx "$name"; then
      fail_out "$name is required and commit $sha holds no copy of it."
      return 1
    fi
  done
  for name in $present; do
    if ! printf '%s\n' "$required" | grep -qx "$name"; then
      fail_out "$LIBRARY holds $name and $LIBRARY/required does not name it."
      fail_out "  Require it, or remove the copy."
      return 1
    fi
  done
  return 0
}

check_signoffs() {
  note=$1
  sha=$2

  read_required "$sha" || return 1

  # A FAIL anywhere refuses. A note carrying a FAIL and a later PASS for
  # one skill is the normal shape of a half-finished review.
  if printf '%s\n' "$note" | grep -q "^signoff\[$NAME_CLASS\] FAIL"; then
    fail_out "the note carries a FAIL sign-off."
    printf '%s\n' "$note" | grep "^signoff\[$NAME_CLASS\] FAIL" >&2
    return 1
  fi

  for name in $required; do
    lines=$(printf '%s\n' "$note" | grep -c "^signoff\[$name\] PASS " || true)
    if [ "$lines" -eq 0 ]; then
      fail_out "no PASS sign-off for $name on $sha."
      return 1
    fi
    if [ "$lines" -gt 1 ]; then
      fail_out "$name has $lines sign-off lines; one review, one line."
      return 1
    fi
    line=$(printf '%s\n' "$note" | grep "^signoff\[$name\] PASS ")
    got=$(printf '%s\n' "$line" | awk '{print $3}')
    case "$sha" in
      "$got"*) ;;
      *)
        fail_out "the $name sign-off names $got, and the pushed tip is $sha."
        return 1
        ;;
    esac
    if [ ${#got} -lt 7 ]; then
      fail_out "the $name sign-off names $got, too short to identify a commit."
      return 1
    fi
    # Evidence cannot be judged by a script. A floor can be: a review
    # that says what it did takes more than a word or two, and a single
    # character is a rubber stamp with a keystroke behind it.
    # awk collapses repeated separators, so two spaces after PASS
    # cannot push the sha into the evidence and inflate its count.
    ev_words=$(printf '%s\n' "$line" | awk '{print NF - 3}')
    if [ "$ev_words" -lt 3 ]; then
      fail_out "the $name sign-off carries no evidence worth the name."
      fail_out "  Say what the review did, not that it went well."
      return 1
    fi
  done
  return 0
}

# git sends the ref list on stdin. The first reader spends the stream.
gate_refs=$(cat)

# Each pushed tip needs its sign-off. A branch deletion merges nothing,
# so it is exempt. A push of the notes ref shares a review record, so it
# is exempt too.
zero=0000000000000000000000000000000000000000
refused=0
printf '%s\n' "$gate_refs" | while read -r _local_ref local_sha remote_ref _remote_sha; do
  [ -z "$local_sha" ] && continue
  [ "$local_sha" = "$zero" ] && continue
  case "$remote_ref" in refs/notes/*) continue ;; esac
  commit_sha=$(git rev-parse --quiet --verify "$local_sha^{commit}" || echo "$local_sha")
  note=$(git notes --ref=reviews show "$commit_sha" 2>/dev/null || true)
  if ! check_signoffs "$note" "$commit_sha"; then
    echo "  Run the required reviews, then record them on $commit_sha:" >&2
    echo "    git notes --ref=reviews add -m 'signoff[<skill>] PASS $commit_sha <evidence>' $commit_sha" >&2
    echo "  One line for each name in $LIBRARY/required." >&2
    echo "  The signoff-driver skill states the whole procedure." >&2
    exit 1
  fi
done || refused=1
[ "$refused" = 0 ] || exit 1
echo "signoff-gate: ok"
