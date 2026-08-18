#!/bin/sh
# Install the sign-off gate into the repository this runs in.
#
# Take the first argument as the path to a checkout of the skills
# repository, and the rest as the reviews to require.
#
#   sh /path/to/skills/scripts/install.sh /path/to/skills review-tests
#
# This is the install. Documentation points at this file rather than
# repeating its steps, because a repeated list drifts and a reader
# runs the drifted one.
set -e

if [ "$#" -lt 2 ]; then
  echo "usage: install.sh <path-to-skills-checkout> <review> [review...]" >&2
  exit 2
fi

source=$1
shift

if [ ! -d "$source/skills" ]; then
  echo "install: $source holds no skills directory." >&2
  exit 1
fi
# git resolves the hooks directory, so this works in a worktree, where
# .git is a file naming the real directory, and refuses outside a
# repository.
hookdir=$(git rev-parse --git-path hooks 2>/dev/null) || {
  echo "install: run this in the root of a git repository." >&2
  exit 1
}

mkdir -p .review-skills scripts

for review in "$@"; do
  # The gate greps this name, so refuse here what it refuses there.
  # A name holding a slash would otherwise copy from outside the
  # library and write a path into the required list.
  case $review in
    review-*[!a-z0-9-]* | *--* | *- | review-)
      echo "install: \"$review\" is not a legal review name." >&2
      exit 1
      ;;
    review-?*) ;;
    *)
      echo "install: \"$review\" is not a review name; one starts with review-." >&2
      exit 1
      ;;
  esac
  if [ ! -f "$source/skills/$review/SKILL.md" ]; then
    echo "install: $source holds no skill named $review." >&2
    exit 1
  fi
done

for review in "$@"; do
  rm -rf ".review-skills/$review"
  cp -r "$source/skills/$review" .review-skills/
done

printf '%s\n' "$@" > .review-skills/required
cp "$source/scripts/signoff-gate.sh" scripts/

# A repository that adopts a gate usually runs a hook already. Losing
# it silently would remove a control its author chose, so an existing
# hook stops the install and the reader decides.
hook=$hookdir/pre-push
if [ -e "$hook" ] && ! grep -q 'signoff-gate.sh' "$hook"; then
  echo "install: $hook already exists and does not call the gate." >&2
  echo "  Add this line to it, or move it aside and run this again:" >&2
  echo "    exec sh scripts/signoff-gate.sh" >&2
  exit 1
fi

# The executable bit is the step that is easy to miss. Without it git
# ignores the hook, prints a hint, and the push goes through
# unreviewed.
mkdir -p "$hookdir"
printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' > "$hook"
chmod +x "$hook"

echo "install: the gate is in scripts/, the criteria are in .review-skills/."
echo "  Commit both. The gate reads them from the commit being pushed."
echo "  Required: $*"
