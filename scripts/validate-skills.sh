#!/bin/sh
# The spec check. Every skill directory holds a SKILL.md, its
# frontmatter carries a name and a description, and the name equals the
# directory name. The spec makes that last rule load-bearing: a
# consumer finds a skill by its directory.
set -e
fail=0
for dir in skills/*/ ecosystem/*/; do
  [ -d "$dir" ] || continue
  name=$(basename "$dir")
  f="${dir}SKILL.md"
  if [ ! -f "$f" ]; then
    echo "validate: $dir holds no SKILL.md" >&2
    fail=1
    continue
  fi
  head -1 "$f" | grep -qx -- '---' || {
    echo "validate: $f does not open with frontmatter" >&2
    fail=1
    continue
  }
  fm=$(sed -n '2,/^---$/p' "$f")
  declared=$(printf '%s\n' "$fm" | sed -n 's/^name: *//p')
  desc=$(printf '%s\n' "$fm" | sed -n 's/^description: *//p')
  [ -n "$declared" ] || { echo "validate: $f declares no name" >&2; fail=1; }
  [ -n "$desc" ] || { echo "validate: $f declares no description" >&2; fail=1; }
  if [ -n "$declared" ] && [ "$declared" != "$name" ]; then
    echo "validate: $f declares '$declared' and its directory is '$name'" >&2
    fail=1
  fi
done
[ "$fail" -eq 0 ] && echo "validate: ok"
exit "$fail"
