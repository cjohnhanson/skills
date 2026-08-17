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
set -e

# One legal skill name. The validator and this gate must agree, or a
# name this gate cannot match becomes a FAIL nobody sees.
NAME_CLASS='[a-z0-9][a-z0-9-]*'

check_signoffs() {
  note=$1
  sha=$2
  library=$3

  # The required set is what the repository carries. A directory named
  # review-* in the library is a required check. Removing one is a
  # deletion in the diff, which a reviewer reads.
  required=$(ls "$library" 2>/dev/null | grep "^review-" || true)
  if [ -z "$required" ]; then
    echo "signoff-gate: no review skill in $library, so this gate checks nothing." >&2
    echo "  Add the reviews a change must pass, or remove this hook." >&2
    return 1
  fi

  # A FAIL anywhere refuses. A note carrying both a FAIL and a later
  # PASS for one skill is the normal shape of a half-finished review.
  if printf '%s\n' "$note" | grep -q "^signoff\[$NAME_CLASS\] FAIL"; then
    echo "signoff-gate: the note carries a FAIL sign-off." >&2
    printf '%s\n' "$note" | grep "^signoff\[$NAME_CLASS\] FAIL" >&2
    return 1
  fi

  for name in $required; do
    lines=$(printf '%s\n' "$note" | grep -c "^signoff\[$name\] PASS " || true)
    if [ "$lines" -eq 0 ]; then
      echo "signoff-gate: no PASS sign-off for $name on $sha." >&2
      return 1
    fi
    if [ "$lines" -gt 1 ]; then
      echo "signoff-gate: $name has $lines sign-off lines; one review, one line." >&2
      return 1
    fi
    line=$(printf '%s\n' "$note" | grep "^signoff\[$name\] PASS ")
    got=$(printf '%s\n' "$line" | awk '{print $3}')
    # The sha may be written short. It must name this commit.
    case "$sha" in
      "$got"*) ;;
      *)
        echo "signoff-gate: the $name sign-off names $got, and the pushed tip is $sha." >&2
        return 1
        ;;
    esac
    if [ ${#got} -lt 7 ]; then
      echo "signoff-gate: the $name sign-off names $got, which is too short to identify a commit." >&2
      return 1
    fi
    evidence=$(printf '%s\n' "$line" | cut -d' ' -f4-)
    if [ -z "$evidence" ]; then
      echo "signoff-gate: the $name sign-off carries no evidence." >&2
      return 1
    fi
  done
  return 0
}

# Sourcing this file with SIGNOFF_GATE_LIB set defines the function and
# runs nothing, so a test can exercise each guard directly.
[ -n "${SIGNOFF_GATE_LIB:-}" ] && return 0

# git sends the ref list on stdin. The first reader spends the stream.
gate_refs=$(cat)

# Each pushed tip needs its sign-off. A branch deletion merges nothing,
# so it is exempt. A push of the notes ref shares a review record, so
# it is exempt too.
zero=0000000000000000000000000000000000000000
printf '%s\n' "$gate_refs" | while read -r _local_ref local_sha remote_ref _remote_sha; do
  [ -z "$local_sha" ] && continue
  [ "$local_sha" = "$zero" ] && continue
  case "$remote_ref" in refs/notes/*) continue ;; esac
  commit_sha=$(git rev-parse --quiet --verify "$local_sha^{commit}" || echo "$local_sha")
  note=$(git notes --ref=reviews show "$commit_sha" 2>/dev/null || true)
  if ! check_signoffs "$note" "$commit_sha" .review-skills; then
    echo "  Run the required reviews, then record them on $commit_sha:" >&2
    echo "    git notes --ref=reviews add -m 'signoff[<skill>] PASS $commit_sha <evidence>' $commit_sha" >&2
    echo "  One line for each name that \`gaff reviews\` prints." >&2
    echo "  The signoff-driver skill states the whole procedure." >&2
    exit 1
  fi
done
echo "signoff-gate: ok"
