#!/bin/sh
# The commit gate. A commit needs skills that meet the spec. This
# repository holds no code, so the check is the validator.
set -e
echo "commit-gate: validate"
sh scripts/validate-skills.sh
echo "commit-gate: the validator's own tests"
sh scripts/tests/validate-skills.test.sh >/dev/null
echo "commit-gate: the gate in place"
sh scripts/tests/gate-in-place.test.sh >/dev/null
echo "commit-gate: the gate's own tests"
sh scripts/tests/signoff-gate.test.sh >/dev/null
echo "commit-gate: ok"
