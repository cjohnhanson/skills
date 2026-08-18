#!/bin/sh
# The gate must refuse an unreviewed push in a repository that holds
# it, and accept a reviewed one.
#
# The fixtures copy from this checkout rather than cloning, and are
# otherwise the steps README.md documents: copy a criterion, name it in
# required, write the hook, make the hook executable. The executable
# bit is what this exists to catch, because git ignores a hook without
# it and prints only a hint.
set -e
here=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

pass=0
fail=0
note() {
	if [ "$2" = 0 ]; then
		pass=$((pass + 1))
		echo "  ok   $1"
	else
		fail=$((fail + 1))
		echo "  FAIL $1" >&2
	fi
}

cd "$work"
git init -q -b main repo
git init -q --bare remote.git
cd repo
git config user.email t@e
git config user.name t
git remote add origin ../remote.git

mkdir -p .review-skills scripts
cp -r "$here/skills/review-tests" .review-skills/
cp -r "$here/skills/signoff-driver" .review-skills/
cp "$here/scripts/signoff-gate.sh" scripts/
printf 'review-tests\n' >.review-skills/required
hooks=$(git rev-parse --git-path hooks)
printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' >"$hooks/pre-push"
chmod +x "$hooks/pre-push"

echo work >app.txt
git add -- app.txt .review-skills scripts
git commit -q -m "require an independent test review"

git push -q origin main 2>/dev/null &&
	note "an unreviewed push is refused" 1 || note "an unreviewed push is refused" 0

sha=$(git rev-parse HEAD)
git notes --ref=reviews add -m "signoff[review-tests] PASS $sha mutated a guard and a test went red" HEAD
git push -q origin refs/notes/reviews >/dev/null 2>&1 || true
git push -q origin main 2>/dev/null &&
	note "a reviewed push lands" 0 || note "a reviewed push lands" 1
git -C ../remote.git rev-parse main >/dev/null 2>&1 &&
	note "the remote holds the commit" 0 || note "the remote holds the commit" 1

# A hook without the executable bit is the defect that started this.
cd "$work"
rm -rf nobit && git init -q -b main nobit && cd nobit
git config user.email t@e
git config user.name t
git init -q --bare ../nobit-remote.git
git remote add origin ../nobit-remote.git
mkdir -p .review-skills scripts
cp -r "$here/skills/review-tests" .review-skills/
cp -r "$here/skills/signoff-driver" .review-skills/
cp "$here/scripts/signoff-gate.sh" scripts/
printf 'review-tests\n' >.review-skills/required
printf '#!/bin/sh\nexec sh scripts/signoff-gate.sh\n' >.git/hooks/pre-push
echo work >app.txt
git add -- app.txt .review-skills scripts
git commit -q -m "a hook with no executable bit"
git push -q origin main 2>/dev/null &&
	note "a hook with no executable bit does not gate, as git documents" 0 ||
	note "a hook with no executable bit does not gate, as git documents" 1

# A repository that already runs a pre-push hook must compose it with
# the gate. Appending a line does not work: git sends the ref list on
# stdin, and the first reader spends it. These cases run the composed
# hook rather than reading it, because the file's text says nothing
# about what the hook does at push time.
compose_repo() {
	cd "$work"
	rm -rf "$1" && git init -q -b main "$1" && cd "$1"
	git config user.email t@e
	git config user.name t
	git init -q --bare "../$1-remote.git"
	git remote add origin "../$1-remote.git"
	mkdir -p .review-skills scripts
	cp -r "$here/skills/review-tests" .review-skills/
	cp -r "$here/skills/signoff-driver" .review-skills/
	cp "$here/scripts/signoff-gate.sh" scripts/
	printf 'review-tests\n' >.review-skills/required
	# The hook the repository already ran. It records what reached it,
	# so a wrapper that starves it is visible, and it refuses a blank
	# line, as git's own sample pre-push hook does.
	cat >scripts/house-lint.sh <<'LINT'
#!/bin/sh
cat >house-lint.saw
grep -qx '' house-lint.saw && exit 1
exit 0
LINT
}

# The hazard, pinned. An appended line is what a reader reaches for.
compose_repo naive
hooks=$(git rev-parse --git-path hooks)
printf '#!/bin/sh\nsh scripts/house-lint.sh\nsh scripts/signoff-gate.sh\n' \
	>"$hooks/pre-push"
chmod +x "$hooks/pre-push"
echo work >app.txt
git add -- app.txt .review-skills scripts
git commit -q -m "a hook with an appended line"
git push -q origin main 2>/dev/null &&
	note "an appended line gates nothing, which is why the wrapper exists" 0 ||
	note "an appended line gates nothing, which is why the wrapper exists" 1

# The wrapper the README documents.
compose_repo composed
hooks=$(git rev-parse --git-path hooks)
cat >"$hooks/pre-push" <<'HOOK'
#!/bin/sh
refs=$(cat)
feed() { [ -n "$refs" ] && printf '%s\n' "$refs"; }
feed | sh scripts/house-lint.sh "$@" || exit $?
feed | sh scripts/signoff-gate.sh "$@" || exit $?
HOOK
chmod +x "$hooks/pre-push"
echo work >app.txt
git add -- app.txt .review-skills scripts
git commit -q -m "a hook composed as the README documents"
git push -q origin main 2>/dev/null &&
	note "the documented wrapper refuses an unreviewed push" 1 ||
	note "the documented wrapper refuses an unreviewed push" 0

sha=$(git rev-parse HEAD)
git notes --ref=reviews add \
	-m "signoff[review-tests] PASS $sha mutated a guard and a test went red" HEAD
git push -q origin main 2>/dev/null &&
	note "the documented wrapper lands a reviewed push" 0 ||
	note "the documented wrapper lands a reviewed push" 1

# The wrapper's one job is handing each reader the same list. A reader
# starved of it lints nothing and exits 0, which is the round-nineteen
# defect moved one reader over.
grep -q "refs/heads/main" house-lint.saw &&
	note "the wrapper hands the ref list to the hook it wraps" 0 ||
	note "the wrapper hands the ref list to the hook it wraps" 1

# Git runs a pre-push hook with an empty ref list when a push moves
# nothing, so an empty stream cannot mean a spent stream. house-lint
# refuses a blank line, so this also catches a wrapper that turns an
# empty list into one.
git push -q origin main 2>/dev/null &&
	note "a push that moves nothing is not refused" 0 ||
	note "a push that moves nothing is not refused" 1

echo "gate-in-place: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
