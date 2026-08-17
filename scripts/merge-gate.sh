#!/bin/sh
# The merge gate. This repository merges by direct push, so this
# pre-push hook is the merge check. A push needs valid skills and the
# recorded sign-off that the review skills themselves define.
#
# The review criteria live here, so this repository holds itself to
# them. A change to a criterion is reviewed by the criteria it changes.
set -e

# git sends the ref list on stdin. The first reader spends the stream.
gate_refs=$(cat)

echo "merge-gate: validate"
sh scripts/validate-skills.sh

# The sign-off check. Every required review skill needs one PASS line
# in the note, and the line names the tip it reviewed.
#
# The required list has two sources that must agree: `reviews:` in
# .gaff/gaff.yml names the policy, and the vendored library names what
# a reviewer could read. A skill in one and not the other refuses, so
# a commit cannot shrink the required set by one edit.
check_signoffs() {
  note=$1
  sha=$2
  library=$3

  # gaff owns the list. A gate that parsed the config file by hand
  # would break when the format moves, and it would fail open: an
  # unmatched line yields an empty list, and an empty list demands
  # nothing.
  required=$(gaff reviews) || {
    echo "merge-gate: gaff could not read the required reviews." >&2
    echo "  A repo that states no policy must not merge as though none is required." >&2
    return 1
  }
  vendored=$(ls "$library" 2>/dev/null | grep '^review-' || true)

  # An empty list is an author's stated choice, and gaff already
  # separated it from an absent one: an absent policy exits nonzero
  # above. A repo that requires no review must still carry no review
  # skill, or the two sources disagree.
  if [ -z "$required" ]; then
    if [ -n "$vendored" ]; then
      echo "merge-gate: no review is required, and the library still holds:" >&2
      printf '%s\n' "$vendored" | sed 's/^/    /' >&2
      echo "  Require them in .gaff/gaff.yml, or remove them." >&2
      return 1
    fi
    return 0
  fi

  for name in $required; do
    if ! printf '%s\n' "$vendored" | grep -qx "$name"; then
      echo "merge-gate: $name is required but not vendored in $library." >&2
      return 1
    fi
  done
  for name in $vendored; do
    if ! printf '%s\n' "$required" | grep -qx "$name"; then
      echo "merge-gate: $name is vendored but not required by gaff reviews." >&2
      return 1
    fi
  done

  # A FAIL anywhere refuses. A mixed note is the normal shape of a
  # half-done review, and presence-only matching would pass it.
  if printf '%s\n' "$note" | grep -q '^signoff\[[a-z-]*\] FAIL'; then
    echo "merge-gate: the note carries a FAIL sign-off." >&2
    printf '%s\n' "$note" | grep '^signoff\[[a-z-]*\] FAIL' >&2
    return 1
  fi

  for name in $required; do
    lines=$(printf '%s\n' "$note" | grep -c "^signoff\[$name\] PASS " || true)
    if [ "$lines" -eq 0 ]; then
      echo "merge-gate: no PASS sign-off for $name on $sha." >&2
      return 1
    fi
    if [ "$lines" -gt 1 ]; then
      echo "merge-gate: $name has $lines sign-off lines; one review, one line." >&2
      return 1
    fi
    line=$(printf '%s\n' "$note" | grep "^signoff\[$name\] PASS ")
    got=$(printf '%s\n' "$line" | awk '{print $3}')
    if [ "$got" != "$sha" ]; then
      echo "merge-gate: the $name sign-off names $got, and the pushed tip is $sha." >&2
      return 1
    fi
    evidence=$(printf '%s\n' "$line" | cut -d' ' -f4-)
    if [ -z "$evidence" ]; then
      echo "merge-gate: the $name sign-off carries no evidence." >&2
      return 1
    fi
  done
  return 0
}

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
    echo "  One line for each skill in the reviews: block of .gaff/gaff.yml." >&2
    echo "  The signoff-driver skill states the whole procedure." >&2
    exit 1
  fi
done
echo "merge-gate: ok"
