#!/bin/sh
# The merge gate for this repository. This repository holds the review
# standard, so it holds itself to it: the skills must meet the spec,
# and the push needs the same sign-off record a consuming repository
# needs.
#
# A consuming repository copies scripts/signoff-gate.sh alone. The
# validation below is specific to a repository of skills.
set -e

gate_refs=$(cat)

echo "merge-gate: validate"
sh scripts/validate-skills.sh
echo "merge-gate: tests"
sh scripts/tests/validate-skills.test.sh >/dev/null
sh scripts/tests/signoff-gate.test.sh >/dev/null
sh scripts/tests/gate-in-place.test.sh >/dev/null

# This repository is the source of the criteria, so it holds no copies.
# Its library is the live directory, and its policy sits beside it.
SIGNOFF_LIBRARY=skills
export SIGNOFF_LIBRARY
# Print nothing when git sent no refs. printf on an empty value emits
# a blank line, which reaches a reader as a malformed ref.
feed() { [ -n "$gate_refs" ] && printf '%s\n' "$gate_refs"; }
feed | sh scripts/signoff-gate.sh
