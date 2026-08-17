#!/bin/sh
# The commit gate. A commit needs skills that meet the spec. This
# repository holds no code, so the check is the validator.
set -e
echo "commit-gate: validate"
sh scripts/validate-skills.sh
echo "commit-gate: ok"
