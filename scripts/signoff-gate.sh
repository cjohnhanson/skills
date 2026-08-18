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
# It needs git, a POSIX shell, and mktemp. It has no test seam: its tests
# run it as a program, because a seam that skips the checks is a way to
# turn the gate off.
set -e

LIBRARY=${SIGNOFF_LIBRARY:-.review-skills}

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

  # Every git read is checked. A failed read that only loses its
  # output looks exactly like an empty file, and an empty policy is
  # the state this gate exists to refuse.
  if ! git cat-file -e "$sha:$LIBRARY/required" 2>/dev/null; then
    fail_out "commit $sha holds no $LIBRARY/required file."
    fail_out "  List the reviews a change must pass, one name to a line,"
    fail_out "  and commit it. This gate reads the commit, not the tree."
    return 1
  fi
  if ! required_raw=$(git show "$sha:$LIBRARY/required" 2>/dev/null); then
    fail_out "cannot read $LIBRARY/required from commit $sha."
    return 1
  fi
  required=$(printf '%s\n' "$required_raw" | grep -v '^[[:space:]]*$' | grep -v '^#' || true)
  if [ -z "$required" ]; then
    fail_out "$LIBRARY/required names no review, so this gate would check nothing."
    return 1
  fi

  # A name a gate cannot match is a FAIL nobody sees, so a name outside
  # the class this gate greps is refused rather than trusted.
  for name in $required; do
    case "$name" in
      review-*[!a-z0-9-]* | *--* | *- )
        fail_out "$LIBRARY/required names \"$name\", which is not a legal review name."
        fail_out "  Use lowercase letters and digits, with single hyphens between them."
        return 1
        ;;
      review-?* ) ;;
      * )
        fail_out "$LIBRARY/required names \"$name\", which is not a review name."
        fail_out "  A review name starts with review-, because the library holds review-* copies."
        return 1
        ;;
    esac
  done

  # The read above proves this tree exists, so this cannot fail on a
  # sound repository. Checked anyway, like the two reads below: a lost
  # read would otherwise read as a library holding nothing.
  if ! entries=$(git ls-tree --name-only "$sha:$LIBRARY" 2>/dev/null); then
    fail_out "commit $sha holds no $LIBRARY directory."
    return 1
  fi

  # A copy states criteria when its SKILL.md carries frontmatter with a
  # name and a description, and a body under it. Comparing one line
  # accepted a file holding nothing but the opening marker.
  present=""
  for entry in $(printf '%s\n' "$entries" | grep "^review-" || true); do
    if ! git cat-file -e "$sha:$LIBRARY/$entry/SKILL.md" 2>/dev/null; then
      fail_out "$LIBRARY/$entry holds no SKILL.md, so no reviewer can read it."
      return 1
    fi
      # cat-file -e above proves the object exists, so this read fails
    # only on a broken repository. It is checked anyway: a lost read
    # would otherwise look like a skill stating nothing.
  if ! skill=$(git show "$sha:$LIBRARY/$entry/SKILL.md" 2>/dev/null); then
      fail_out "cannot read $LIBRARY/$entry/SKILL.md from commit $sha."
      return 1
    fi
    if ! printf '%s\n' "$skill" | awk '
      NR == 1 { if ($0 != "---") exit 1; next }
      !closed && $0 == "---" { closed = 1; next }
      !closed && /^name:/ { named = 1 }
      !closed && /^description:/ { described = 1 }
      closed && NF { body = 1 }
      END { exit (named && described && body) ? 0 : 1 }   # body implies closed
    '; then
      fail_out "$LIBRARY/$entry/SKILL.md states no criteria."
      fail_out "  A skill opens with frontmatter holding a name and a description,"
      fail_out "  and carries instructions under it."
      return 1
    fi
    present="$present$entry
"
  done

  for name in $required; do
    if ! printf '%s' "$present" | grep -qxF "$name"; then
      fail_out "$name is required and commit $sha holds no copy of it."
      return 1
    fi
  done
  for name in $present; do
    if ! printf '%s\n' "$required" | grep -qxF "$name"; then
      fail_out "$LIBRARY holds $name and $LIBRARY/required does not name it."
      fail_out "  Require it, or remove the copy."
      return 1
    fi
  done
  return 0
}

# The policy comes from the commit, so it must never expand against the
# working tree. Without this, a policy line holding a glob expands
# against whatever directories happen to sit beside the gate, and the
# enforced set is then read from the tree rather than from the commit.
set -f

check_signoffs() {
  note=$1
  sha=$2

  read_required "$sha" || return 1

  # A FAIL at the start of a line refuses, whatever the name between
  # the brackets. A pattern matching only legal names let a FAIL on any
  # other name through, and a reviewer who wrote a FAIL meant it. That
  # holds for a review the policy does not require: the finding is
  # still real. An indented line is prose about a review, not a record
  # of one, which is why the anchor stays.
  if printf '%s\n' "$note" | grep -q "^signoff\[[^]]*\] FAIL"; then
    fail_out "the note carries a FAIL sign-off."
    printf '%s\n' "$note" | grep "^signoff\[[^]]*\] FAIL" >&2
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

# The loop runs in a subshell, so what it enforced comes back by file.
enforced_file=$(mktemp)
trap 'rm -f "$enforced_file"' EXIT
printf '%s\n' "$gate_refs" | while read -r _local_ref local_sha remote_ref _remote_sha; do
  [ -z "$local_sha" ] && continue
  [ "$local_sha" = "$zero" ] && continue
  case "$remote_ref" in refs/notes/*) continue ;; esac
  commit_sha=$(git rev-parse --quiet --verify "$local_sha^{commit}" || echo "$local_sha")
  note=$(git notes --ref=reviews show "$commit_sha" 2>/dev/null || true)
  if check_signoffs "$note" "$commit_sha"; then
    # One line for each ref. A push can carry several, and each has
    # its own policy: a single record would name the last one and
    # present it as covering the push.
    printf '%s: %s\n' "$commit_sha" "$(printf '%s' "$required" | tr '\n' ' ' | sed 's/ *$//')" \
      >> "$enforced_file"
  else
    echo "  Run the required reviews, then record them on $commit_sha:" >&2
    echo "    git notes --ref=reviews add -m 'signoff[<skill>] PASS $commit_sha <evidence>' $commit_sha" >&2
    echo "  One line for each name in $LIBRARY/required." >&2
    echo "  The signoff-driver skill states the whole procedure." >&2
    exit 1
  fi
done || refused=1
[ "$refused" = 0 ] || exit 1
# Name what was enforced. Two states otherwise print one word: every
# required check was applied, and a shorter stale policy was applied.
if [ ! -s "$enforced_file" ]; then
  echo "signoff-gate: ok (no ref needed a review)"
else
  while IFS= read -r line; do
    echo "signoff-gate: ok, enforced on ${line%%:*}:${line#*:}"
  done < "$enforced_file"
fi
