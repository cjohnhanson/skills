#!/bin/sh
# The spec check, from https://agentskills.io/specification.
#
# A skill is a directory holding a SKILL.md. Its frontmatter carries a
# name and a description. The name rules are load-bearing: a consumer
# finds a skill by its directory, and a name that disagrees with the
# directory cannot be found.
set -e
fail=0
note() {
  echo "validate: $1" >&2
  fail=1
}
for dir in skills/*/ ecosystem/*/; do
  [ -d "$dir" ] || continue
  name=$(basename "$dir")
  f="${dir}SKILL.md"
  if [ ! -f "$f" ]; then
    note "$dir holds no SKILL.md"
    continue
  fi
  if ! head -1 "$f" | grep -qx -- '---'; then
    note "$f does not open with frontmatter"
    continue
  fi
  # The frontmatter must close. A range with no closing marker runs to
  # the end of the file, so a body line spelled `name:` would be read
  # as frontmatter.
  if ! awk 'NR > 1 && $0 == "---" { found = 1; exit } END { exit found ? 0 : 1 }' "$f"; then
    note "$f: the frontmatter never closes."
    continue
  fi
  fm=$(sed -n '2,/^---$/p' "$f")
  declared=$(printf '%s\n' "$fm" | sed -n 's/^name: *//p')
  # A description may fold over several lines, so read from the key to
  # the next key or to the closing marker. A range that ran past the
  # marker read `---` as content, and an empty description passed.
  desc=$(printf '%s\n' "$fm" | awk '
    /^---$/ { inside = 0 }
    inside && /^[a-z][a-z-]*:/ { inside = 0 }
    inside { print }
    /^description:/ { inside = 1; sub(/^description: *>?-?/, ""); print }
  ')

  if [ -z "$declared" ]; then
    note "$f declares no name"
  else
    [ "$declared" = "$name" ] || note "$f declares '$declared' and its directory is '$name'"
    [ "${#declared}" -le 64 ] || note "$f: the name runs past 64 characters"
    printf '%s' "$declared" | grep -qE '^[a-z0-9](-?[a-z0-9])*$' ||
      note "$f: the name '$declared' must hold lowercase letters, digits, and single hyphens, and must not open or close with one"
  fi

  if [ -z "$(printf '%s' "$desc" | tr -d '[:space:]')" ]; then
    note "$f declares no description"
  elif [ "${#desc}" -gt 1024 ]; then
    note "$f: the description runs past 1024 characters"
  fi

  # The description is the most-read sentence in a skill, and this
  # repository holds prose to 25 words for a description. A rule stated
  # and unchecked is a rule nobody keeps: every description breached
  # this cap before the check existed.
  words=$(printf '%s' "$desc" | wc -w | tr -d ' ')
  if [ "$words" -gt 25 ]; then
    note "$f: the description runs $words words. The cap is 25."
  fi

  lines=$(grep -c '' "$f")
  if [ "$lines" -gt 500 ]; then
    note "$f runs $lines lines. The spec asks for under 500; move detail into references/."
  fi
done
[ "$fail" -eq 0 ] && echo "validate: ok"
exit "$fail"
