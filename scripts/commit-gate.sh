#!/bin/sh
# The commit gate. A commit needs skills that meet the spec. This
# repository holds no code, so the check is the validator.
set -e
echo "commit-gate: validate"
sh scripts/validate-skills.sh
echo "commit-gate: the validator's own tests"
sh scripts/tests/validate-skills.test.sh >/dev/null
echo "commit-gate: the documented install"
sh scripts/tests/readme-install.test.sh >/dev/null
sh scripts/tests/readme-drift.test.sh >/dev/null
echo "commit-gate: the gate's own tests"
sh scripts/tests/signoff-gate.test.sh >/dev/null
echo "commit-gate: ok"
