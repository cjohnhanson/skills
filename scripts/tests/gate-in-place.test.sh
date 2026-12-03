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
# A hook in a linked worktree runs with GIT_DIR and GIT_INDEX_FILE set.
# Left set, every git call below acts on that repository, not the fixture.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR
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
	# The hook the repository already ran. It records the stream and
	# the arguments, so a wrapper that starves or misfeeds it is
	# visible, and it refuses a blank line.
	cat >scripts/house-lint.sh <<'LINT'
#!/bin/sh
printf '%s\n' "$@" >house-lint.args
cat >house-lint.saw
grep -qx '' house-lint.saw && exit 1
exit 0
LINT
	chmod +x scripts/house-lint.sh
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
feed | ./scripts/house-lint.sh "$@" || exit $?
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
# defect moved one reader over. Compare against what git sent rather
# than searching for a branch name, which a fabricated line also holds.
zero=0000000000000000000000000000000000000000
want="refs/heads/main $sha refs/heads/main $zero"
[ "$(cat house-lint.saw)" = "$want" ] &&
	note "the wrapper hands the hook the list git sent" 0 ||
	note "the wrapper hands the hook the list git sent" 1

# Git passes the remote name and URL to a pre-push hook. A hook that
# branches on them takes the wrong branch when the wrapper drops them.
grep -qx 'origin' house-lint.args &&
	note "the wrapper forwards the arguments git passed" 0 ||
	note "the wrapper forwards the arguments git passed" 1

# The wrapper propagates a refusal from the hook it wraps. Without
# `|| exit $?` the push carries on and the old hook's verdict is lost.
# The note here is valid, so the gate would pass: only house-lint can
# refuse, which is what makes this case measure the propagation.
compose_repo refusing
cat >scripts/house-lint.sh <<'LINT'
#!/bin/sh
cat >/dev/null
echo "house-lint: refusing, trailing whitespace" >&2
exit 1
LINT
chmod +x scripts/house-lint.sh
hooks=$(git rev-parse --git-path hooks)
cat >"$hooks/pre-push" <<'HOOK'
#!/bin/sh
refs=$(cat)
feed() { [ -n "$refs" ] && printf '%s\n' "$refs"; }
feed | ./scripts/house-lint.sh "$@" || exit $?
feed | sh scripts/signoff-gate.sh "$@" || exit $?
HOOK
chmod +x "$hooks/pre-push"
echo work >app.txt
git add -- app.txt .review-skills scripts
git commit -q -m "a wrapped hook that refuses"
sha=$(git rev-parse HEAD)
git notes --ref=reviews add \
	-m "signoff[review-tests] PASS $sha mutated a guard and a test went red" HEAD
git push -q origin main 2>/dev/null &&
	note "a refusal from the wrapped hook stops the push" 1 ||
	note "a refusal from the wrapped hook stops the push" 0
git -C ../refusing-remote.git rev-parse main >/dev/null 2>&1 &&
	note "the remote took nothing when the wrapped hook refused" 1 ||
	note "the remote took nothing when the wrapped hook refused" 0

# The kernel reads a shebang; `sh <file>` treats it as a comment. A
# wrapped hook naming any interpreter but sh loses it, and the failure
# is silent. /bin/echo stands in for that interpreter, because it is a
# binary every POSIX system has and its output is visible in the push.
compose_repo shebang
printf '#!/bin/echo honored-by-kernel\n' >scripts/house-lint.sh
chmod +x scripts/house-lint.sh
hooks=$(git rev-parse --git-path hooks)
cat >"$hooks/pre-push" <<'HOOK'
#!/bin/sh
refs=$(cat)
feed() { [ -n "$refs" ] && printf '%s\n' "$refs"; }
feed | ./scripts/house-lint.sh "$@" || exit $?
feed | sh scripts/signoff-gate.sh "$@" || exit $?
HOOK
chmod +x "$hooks/pre-push"
echo work >app.txt
git add -- app.txt .review-skills scripts
git commit -q -m "a wrapped hook naming its own interpreter"
git push origin main 2>&1 | grep -q 'honored-by-kernel' &&
	note "the wrapped hook runs under the interpreter its shebang names" 0 ||
	note "the wrapped hook runs under the interpreter its shebang names" 1

cd "$work/composed"
# Git runs a pre-push hook with an empty ref list when a push moves
# nothing, so an empty stream cannot mean a spent stream. house-lint
# refuses a blank line, so this also catches a wrapper that turns an
# empty list into one.
git push -q origin main 2>/dev/null &&
	note "a push that moves nothing is not refused" 0 ||
	note "a push that moves nothing is not refused" 1

# Two sessions writing one notes ref collide. The loser of a --force is
# a sign-off nobody sees again, so signoff-driver documents a merge
# instead. These run both paths against a real remote.
cd "$work"
rm -rf raceA raceB race-remote.git && git init -q --bare -b main race-remote.git
git init -q -b main raceA && cd raceA
git config user.email t@e && git config user.name t
git remote add origin ../race-remote.git
echo work >app.txt && git add -- app.txt && git commit -q -m base
sha=$(git rev-parse HEAD)
git push -q origin main
git notes --ref=reviews add -m "signoff[review-tests] PASS $sha ran the suite cold" HEAD
git push -q origin refs/notes/reviews

cd "$work" && git clone -q race-remote.git raceB
cd raceB && git config user.email t@e && git config user.name t
git fetch -q origin '+refs/notes/reviews:refs/notes/reviews'
# B writes its own sign-off without seeing A's newer one
cd "$work/raceA"
git notes --ref=reviews add -f -m "signoff[review-tests] PASS $sha ran the suite cold
signoff[review-docs] PASS $sha swept every prose surface" HEAD
git push -q origin refs/notes/reviews
cd "$work/raceB"
git notes --ref=reviews add -f -m "signoff[review-code] PASS $sha read the diff and the neighbours" HEAD
git push -q origin refs/notes/reviews 2>/dev/null &&
	note "a diverged notes push is rejected" 1 ||
	note "a diverged notes push is rejected" 0

# The documented recovery.
git fetch -q origin '+refs/notes/reviews:refs/notes/origin-reviews'
git notes --ref=reviews merge -q -s cat_sort_uniq refs/notes/origin-reviews >/dev/null 2>&1
git push -q origin refs/notes/reviews 2>/dev/null &&
	note "the documented merge lands the notes push" 0 ||
	note "the documented merge lands the notes push" 1
merged=$(git notes --ref=reviews show "$sha" 2>/dev/null)
printf '%s\n' "$merged" | grep -q 'signoff\[review-code\]' &&
	printf '%s\n' "$merged" | grep -q 'signoff\[review-docs\]' &&
	printf '%s\n' "$merged" | grep -q 'signoff\[review-tests\]' &&
	note "the merge keeps every sign-off both sides wrote" 0 ||
	note "the merge keeps every sign-off both sides wrote" 1
[ "$(printf '%s\n' "$merged" | grep -c 'signoff\[review-tests\]')" = 1 ] &&
	note "a line written by both sides appears once" 0 ||
	note "a line written by both sides appears once" 1

echo "gate-in-place: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
