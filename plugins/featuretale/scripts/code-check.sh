#!/usr/bin/env sh
# featuretale code-check.sh: code-level gates on the files a branch changed.
#
# Runs a command from architectures/_project.md and maps its result to PASS / FAIL /
# NOT-EVALUATED, reporting only problems in files this branch changed.
#
# Usage:
#   code-check.sh complexity [--base <branch>] [--worktree]
#       Runs cmd_complexity. "<files>" in the command is replaced with the changed source
#       files, "<max>" with complexity_max (default 10). A non-zero exit means a function,
#       method or block is above the limit. If complexity_match is set, only output lines
#       matching that regex count (other problems the command reports are ignored).
#   code-check.sh deps [--base <branch>] [--worktree]
#       Runs cmd_dep_check (circular dependencies). A non-zero exit is FAIL when the output
#       names a changed file, else NOT-EVALUATED (cycles only in files this branch didn't touch).
#   code-check.sh comments [--base <branch>] [--worktree] [--file <path>]
#       Lists comments this branch added that break the comment rules (conventions §13):
#       entry (on a single enum member, map/object entry or list item), long (over 3 lines),
#       history (change history: "added for", "updated", task ids, dates), comparison
#       ("same as", "unlike", "sharper reason"), naming (why a name was chosen), appended
#       (new lines added to an existing comment instead of editing it). Full-line //, #,
#       --, /* */ comments; Python docstrings are not read. Each item is fixed, or justified
#       in the tracker log. FAIL lists them; PASS when there are none.
#   --base      base branch (default: base_branch in _project.md, else main)
#   --worktree  include uncommitted and untracked changes
#   --file      comments only: check one file's uncommitted lines against HEAD (all lines
#               if untracked); used by the edit hook (comment-hook.sh)
#
# Output: key=value lines (result, check, reason, files), then "---" and the command's
# output lines that name a changed file (all output if none do).
# Exit codes: 0 PASS, 1 FAIL, 2 NOT-EVALUATED, 64 usage.

set -eu

die() { printf 'code-check.sh: %s\n' "$*" >&2; exit 64; }

git rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository"
ROOT=$(git rev-parse --show-toplevel)
PROFILE="$ROOT/architectures/_project.md"

profile_get() {
  [ -f "$PROFILE" ] || return 0
  awk -v k="$1" '
    { sub(/\r$/, "") }
    NR == 1 { if ($0 != "---") exit; next }
    $0 == "---" { exit }
    index($0, k ":") == 1 {
      v = substr($0, length(k) + 2)
      sub(/[ \t]+#.*$/, "", v); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v)
      if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
      print v; exit
    }' "$PROFILE"
}

check=${1:-}
case "$check" in
  complexity|deps|comments) shift ;;
  -h|--help|"") sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//'; [ -n "$check" ] && exit 0; exit 64 ;;
  *) die "unknown check '$check' (complexity, deps, comments)" ;;
esac

base=""; worktree=0; one=""
while [ $# -gt 0 ]; do
  case "$1" in
    --base) [ $# -ge 2 ] || die "--base needs a branch"; base=$2; shift 2 ;;
    --worktree) worktree=1; shift ;;
    --file) [ $# -ge 2 ] || die "--file needs a path"; one=$2; shift 2 ;;
    *) die "unknown option '$1'" ;;
  esac
done
[ -z "$one" ] || [ "$check" = comments ] || die "--file works with the comments check only"
[ -n "$base" ] || base=$(profile_get base_branch)
[ -n "$base" ] || base=main

# The new-side line numbers of a "git diff -U0", one per line. A line that replaces a removed one
# (an in-place edit) carries an "m" suffix, so editing a comment isn't read as appending.
added_lines() {
  awk '/^@@/ { o = $2; sub(/^-/, "", o); k = split(o, b, ","); oc = (k > 1) ? b[2] + 0 : 1
    s = $3; sub(/^\+/, "", s); n = split(s, a, ","); st = a[1] + 0; c = (n > 1) ? a[2] + 0 : 1
    for (i = 0; i < c; i++) print (st + i) (i < oc ? "m" : "") }'
}

# comment_findings <path> <added line numbers | all>: reads the file on stdin.
comment_findings() {
  case "${1##*.}" in
    js|jsx|mjs|cjs|ts|tsx|vue|svelte|java|kt|kts|scala|go|rs|swift|dart|c|cc|cpp|h|hpp|cs|m|groovy) style=c ;;
    php) style=php ;;
    py|rb|sh|bash|pl|r) style=hash ;;
    sql|lua|hs) style=dash ;;
    *) return 0 ;;
  esac
  ADDED="$2" awk -v style="$style" -v path="$1" -v Q="'" '
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    function has(text, alts) { return text ~ ("(^|[^a-z0-9_])(" alts ")([^a-z0-9_]|$)") }
    BEGIN { all = (ENVIRON["ADDED"] == "all"); n = split(ENVIRON["ADDED"], a, /[ \n]+/); for (i = 1; i <= n; i++) { add[a[i] + 0] = 1; if (a[i] ~ /m$/) mod[a[i] + 0] = 1 } }
    { sub(/\r$/, ""); L[NR] = $0 }
    END {
      inb = 0
      for (i = 1; i <= NR; i++) {
        t = trim(L[i]); com[i] = 0
        if (inb) { com[i] = 1; if (index(t, "*/")) inb = 0; continue }
        if ((style == "c" || style == "php") && substr(t, 1, 2) == "/*") { com[i] = 1; if (!index(substr(t, 3), "*/")) inb = 1; continue }
        if ((style == "c" || style == "php") && substr(t, 1, 2) == "//") com[i] = 1
        if ((style == "hash" || style == "php") && substr(t, 1, 1) == "#" && !(i == 1 && substr(t, 1, 2) == "#!")) com[i] = 1
        if (style == "dash" && substr(t, 1, 2) == "--") com[i] = 1
      }
      entryre = "^(\\[[^]]+\\]|[\"" Q "]?[A-Za-z_$][A-Za-z0-9_$.-]*[\"" Q "]?)[ \t]*(:|=>|=)[^=]"
      kw = "^(const|let|var|val|final|static|public|private|protected|internal|export|import|function|def|class|interface|type|enum|struct|func|fn|if|else|for|while|switch|case|return|throw|await|yield|async|package|using|namespace|try|catch|new)([^A-Za-z0-9_]|$)"
      i = 1
      while (i <= NR) {
        if (!com[i]) { i++; continue }
        st = i; while (i <= NR && com[i]) i++; en = i - 1
        na = 0; nold = 0; nnew = 0; cnt = 0; text = ""
        for (j = st; j <= en; j++) {
          if (all || (j in add)) { na++; if (!(j in mod)) nnew++ } else nold++
          t = trim(L[j]); body = t
          sub(/^(\/\*+|\/\/+|#+|--+|\*+\/|\*+)[ \t]*/, "", body); sub(/[ \t]*\*+\/$/, "", body)
          if (body != "" && body !~ /^@[A-Za-z]/) cnt++
          text = text " " body
        }
        if (!na) continue
        k = en + 1; while (k <= NR && trim(L[k]) == "") k++
        target = (k <= NR) ? trim(L[k]) : ""
        low = tolower(text); kinds = ""
        if (target != "" && target !~ kw && (target ~ /^[A-Z][A-Z0-9_]*,$/ || (target ~ /,$/ && target ~ entryre))) kinds = kinds ",entry"
        # The file header (usage, licence) is documentation that grows: not long, not appended.
        header = (st == 1 || (st == 2 && L[1] ~ /^(#!|<\?php)/))
        if (cnt > 3 && !header) kinds = kinds ",long"
        if (has(low, "(added|updated|changed|renamed|removed|modified|fixed|introduced|replaced) (for|by|from|in|to|on|as part of)|fix(es|ed)? for|previously|formerly|used to|no longer|until now") ||
            text ~ /(^|[^A-Za-z0-9])(T[0-9]+|BUG-[0-9]+)([^A-Za-z0-9]|$)/ || text ~ /20[0-9][0-9]-[01][0-9]-[0-3][0-9]/ ||
            low ~ /^ *(new|old|update|updated|edit|edited|changed|change): /) kinds = kinds ",history"
        if (has(low, "same as|same marker|same reason|same kind|as above|see above|as before|unlike|sharper|like the (one|line|entry|key|member|case) (above|before)")) kinds = kinds ",comparison"
        if (has(low, "(named|renamed|called) [^ ]+ (to|so|because)|naming")) kinds = kinds ",naming"
        if (nold && nnew && !header) kinds = kinds ",appended"
        if (kinds == "") continue
        first = trim(text); if (length(first) > 80) first = substr(first, 1, 77) "..."
        printf "%s:%d-%d\t%s\t%s\n", path, st, en, substr(kinds, 2), first
      }
    }'
}

report() { # report <result> <reason> <files> <output>
  printf 'result=%s\ncheck=%s\nreason=%s\nfiles=%s\n---\n' "$1" "$check" "$2" "$3"
  [ -n "$4" ] && printf '%s\n' "$4"
  case "$1" in PASS) exit 0 ;; FAIL) exit 1 ;; *) exit 2 ;; esac
}

# One file against HEAD (the edit hook): no base branch needed.
if [ -n "$one" ]; then
  one=$(printf '%s' "$one" | tr '\\' '/')
  case "$one" in
    /*|[A-Za-z]:/*) rel=$(cd "$(dirname -- "$one")" 2>/dev/null && git rev-parse --show-prefix 2>/dev/null)$(basename -- "$one") ;;
    *) rel=$one ;;
  esac
  [ -f "$ROOT/$rel" ] || report NOT-EVALUATED "no such file in this repository: $one" "" ""
  if ! git ls-files --error-unmatch -- "$rel" >/dev/null 2>&1; then
    added="all"
  else
    added=$(git diff -U0 HEAD -- "$rel" 2>/dev/null | added_lines)
  fi
  [ -n "$added" ] || report PASS "no uncommitted lines" "$rel" ""
  hits=$(comment_findings "$rel" "$added" < "$ROOT/$rel")
  [ -z "$hits" ] && report PASS "no added comment breaks the comment rules" "$rel" ""
  n=$(printf '%s\n' "$hits" | awk 'END { print NR }')
  report FAIL "$n added comment(s) to fix or justify (conventions §13)" "$rel" "$hits"
fi

if [ "$check" != comments ]; then
  if [ "$check" = complexity ]; then key=cmd_complexity; else key=cmd_dep_check; fi
  cmd=$(profile_get "$key")
  [ -n "$cmd" ] || report NOT-EVALUATED "no $key in architectures/_project.md" "" ""
fi

git rev-parse --verify --quiet "$base" >/dev/null || {
  git rev-parse --verify --quiet "origin/$base" >/dev/null && base="origin/$base" || die "unknown base branch '$base'"
}
mb=$(git merge-base "$base" HEAD) || die "no merge base between $base and HEAD"

# Changed source files that still exist (docs, data and lockfiles are left out).
if [ "$worktree" = 1 ]; then
  changed=$( { git diff --name-only --diff-filter=ACMR "$mb"; git ls-files --others --exclude-standard; } | sort -u)
else
  changed=$(git diff --name-only --diff-filter=ACMR "$mb" HEAD)
fi
files=$(printf '%s\n' "$changed" | grep -Ei '\.(js|jsx|mjs|cjs|ts|tsx|vue|svelte|py|go|dart|java|kt|kts|rb|php|cs|rs|swift|scala|c|cc|cpp|h|hpp|m)$' \
  | grep -Ev '(^|/)(node_modules|vendor|dist|build|coverage)/' | while IFS= read -r p; do [ -f "$ROOT/$p" ] && printf '%s\n' "$p"; done || true)
flat=$(printf '%s' "$files" | tr '\n' ' ' | sed 's/ *$//')

if [ "$check" = comments ]; then
  [ -n "$files" ] || report NOT-EVALUATED "no changed source files" "" ""
  hits=$(printf '%s
' "$files" | while IFS= read -r p; do
    [ -n "$p" ] || continue
    if [ "$worktree" = 1 ] && ! git ls-files --error-unmatch -- "$p" >/dev/null 2>&1; then
      added="all"
    elif [ "$worktree" = 1 ]; then
      added=$(git diff -U0 "$mb" -- "$p" | added_lines)
    else
      added=$(git diff -U0 "$mb" HEAD -- "$p" | added_lines)
    fi
    [ -n "$added" ] || continue
    if [ "$worktree" = 1 ]; then cat "$ROOT/$p"; else git show "HEAD:$p"; fi | comment_findings "$p" "$added"
  done)
  [ -z "$hits" ] && report PASS "no added comment breaks the comment rules" "$flat" ""
  n=$(printf '%s
' "$hits" | awk 'END { print NR }')
  report FAIL "$n added comment(s) to fix or justify (conventions §13)" "$flat" "$hits"
fi

if [ "$check" = complexity ] && [ -z "$files" ]; then
  report NOT-EVALUATED "no changed source files" "" ""
fi

max=$(profile_get complexity_max); [ -n "$max" ] || max=10
quoted=$(printf '%s\n' "$files" | sed "/^$/d; s/'/'\\\\''/g; s/.*/'&'/" | tr '\n' ' ' | sed 's/ *$//')
run=$(printf '%s' "$cmd" | awk -v f="$quoted" -v m="$max" '{ gsub(/<files>/, f); gsub(/<max>/, m); print }')

set +e
out=$(cd "$ROOT" && sh -c "$run" 2>&1)
rc=$?
set -e

[ "$rc" = 127 ] && report NOT-EVALUATED "$key command not found: $run" "$flat" "$out"
if [ "$rc" = 0 ]; then
  if [ "$check" = complexity ]; then report PASS "$key exited 0 (limit ${max})" "$flat" ""; fi
  report PASS "$key exited 0 (no circular dependencies)" "$flat" ""
fi

# Keep the output lines that name a changed file (full path or path without its first folder).
# git prints forward-slash relative paths; tools on Windows print native ones
# (D:\repo\app\src\x.ts). Compare with separators normalised and case folded, and keep
# the original line for the report.
hits=""
if [ -n "$files" ]; then
  pats=$(printf '%s\n' "$files" | awk 'NF { print; n = index($0, "/"); if (n) print substr($0, n + 1) }' | sort -u)
  hits=$(printf '%s\n' "$out" | PATS="$pats" awk '
    BEGIN { n = split(tolower(ENVIRON["PATS"]), p, "\n") }
    { l = $0; sub(/\r$/, "", l); gsub(/\\/, "/", l); l = tolower(l)
      for (i = 1; i <= n; i++) if (p[i] != "" && index(l, p[i])) { print; next } }')
fi

if [ "$check" = complexity ]; then
  match=$(profile_get complexity_match)
  if [ -n "$match" ]; then
    found=$(printf '%s\n' "$hits" | grep -E -- "$match" || true)
    [ -n "$found" ] && report FAIL "above complexity ${max} in changed files" "$flat" "$found"
    # The tool exited non-zero. Only call that PASS when its output shows it looked at the
    # changed files and reported nothing matching complexity_match for them.
    [ -n "$hits" ] && report PASS "no complexity findings in changed files (other problems from $key ignored; limit ${max})" "$flat" ""
    report NOT-EVALUATED "$key exited $rc but no output line named a changed file (crash, config error or path format?)" "$flat" "$out"
  fi
  [ -n "$hits" ] && report FAIL "above complexity ${max} in changed files" "$flat" "$hits"
  report FAIL "$key exited $rc" "$flat" "$out"
fi
[ -n "$hits" ] && report FAIL "circular dependency through changed files" "$flat" "$hits"
report NOT-EVALUATED "cycles found only in files this branch didn't change (pre-existing)" "$flat" "$out"
