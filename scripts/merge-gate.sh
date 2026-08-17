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

printf '%s\n' "$gate_refs" | sh scripts/signoff-gate.sh
