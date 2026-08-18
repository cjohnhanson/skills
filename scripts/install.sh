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
if [ ! -d .git ]; then
  echo "install: run this in the root of a git repository." >&2
  exit 1
fi

mkdir -p .review-skills scripts

for review in "$@"; do
  if [ ! -f "$source/skills/$review/SKILL.md" ]; then
    echo "install: $source holds no skill named $review." >&2
    exit 1
  fi
  rm -rf ".review-skills/$review"
  cp -r "$source/skills/$review" .review-skills/
done

printf '%s\n' "$@" > .review-skills/required
cp "$source/scripts/signoff-gate.sh" scripts/

# The executable bit is the step that is easy to miss. Without it git
# ignores the hook, prints a hint, and the push goes through
# unreviewed.
printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' > .git/hooks/pre-push
chmod +x .git/hooks/pre-push

echo "install: the gate is in scripts/, the criteria are in .review-skills/."
echo "  Commit both. The gate reads them from the commit being pushed."
echo "  Required: $*"
