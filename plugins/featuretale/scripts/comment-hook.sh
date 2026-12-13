#!/usr/bin/env sh
# featuretale comment-hook.sh: PostToolUse hook for Edit, MultiEdit and Write.
#
# Written instructions alone don't stop an agent from copying a file's comment habits, so
# this runs the comment check (code-check.sh comments --file) on the file just edited and,
# when a comment this edit added breaks the rules (conventions §13), sends the findings
# back to the agent to fix at once. Works in any git repository, with or without
# /flow-setup.
#
# Off: `comment_hook: off` in architectures/_project.md, or FEATURETALE_COMMENT_HOOK=off.
# Input: the hook's JSON on stdin. Exit codes: 0 nothing to report, 2 findings (on stderr).

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

[ "${FEATURETALE_COMMENT_HOOK:-}" = off ] && exit 0
input=$(cat)

# tool_input.file_path, JSON-unescaped (Windows paths arrive as "D:\\dir\\file").
file=$(printf '%s' "$input" | tr -d '\n\r' |
  sed -n 's/.*"file_path"[ \t]*:[ \t]*"\(\([^"\\]\|\\.\)*\)".*/\1/p' | sed 's/\\\\/\\/g; s/\\"/"/g')
[ -n "$file" ] || exit 0
file=$(printf '%s' "$file" | tr '\\' '/')
[ -f "$file" ] || exit 0

cd "$(dirname -- "$file")" 2>/dev/null || exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
profile="$root/architectures/_project.md"
if [ -f "$profile" ] && awk '{ sub(/\r$/, "") } NR == 1 { if ($0 != "---") exit; next } $0 == "---" { exit }
    /^comment_hook:[ \t]*"?off"?([ \t]|#|$)/ { found = 1 } END { exit !found }' "$profile"; then
  exit 0
fi

out=$(sh "$SCRIPT_DIR/code-check.sh" comments --file "$file" 2>/dev/null)
[ $? -eq 1 ] || exit 0

# Keep only findings whose comment text is in this edit, so a comment kept on purpose
# earlier doesn't come back on every later edit of the same file. Only tool_input counts:
# tool_response carries the whole original file.
flat=$(printf '%s' "$input" | tr '\n\r' '  ' | awk '{
  i = index($0, "\"tool_input\""); if (!i) { print; exit }
  rest = substr($0, i); j = index(rest, "\"tool_response\""); print (j ? substr(rest, 1, j - 1) : rest) }')
hits=$(printf '%s\n' "$out" | sed '1,/^---$/d' | while IFS= read -r line; do
  [ -n "$line" ] || continue
  text=$(printf '%s' "$line" | cut -f3 | sed 's/\.\.\.$//')
  re=$(printf '%s' "$text" | tr -cs 'A-Za-z0-9' '\n' | sed '/^$/d' | head -n 4 | paste -sd'#' - | sed 's/#/[^A-Za-z0-9]+/g')
  if [ -z "$re" ] || printf '%s' "$flat" | grep -Eq -- "$re"; then printf '%s\n' "$line"; fi
done)
[ -n "$hits" ] || exit 0

{
  echo "featuretale comment check: comments this edit added break the comment rules."
  printf '%s\n' "$hits" | awk -F '\t' '{ printf "  %s  [%s]  %s\n", $1, $2, $3 }'
  echo "Fix them now, in this file:"
  echo "  entry      no comment on a single enum member, object/map key or list item: delete it, or"
  echo "             move one line above the whole declaration, or name the value (a constant)"
  echo "  long       1-3 lines: say what the block is for and why it is needed"
  echo "  history    no change history, task ids or dates: describe the code as it is now"
  echo "  comparison each comment stands alone: no 'same as above', 'unlike'"
  echo "  naming     no story of why a name was chosen: the name says it"
  echo "  appended   edit the existing comment in place instead of adding lines to it"
  echo "If one must stay as it is, say why to the user."
} >&2
exit 2
