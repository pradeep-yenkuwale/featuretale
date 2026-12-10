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
#   --base      base branch (default: base_branch in _project.md, else main)
#   --worktree  include uncommitted and untracked changes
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
  complexity|deps) shift ;;
  -h|--help|"") sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; [ -n "$check" ] && exit 0; exit 64 ;;
  *) die "unknown check '$check' (complexity, deps)" ;;
esac

base=""; worktree=0
while [ $# -gt 0 ]; do
  case "$1" in
    --base) [ $# -ge 2 ] || die "--base needs a branch"; base=$2; shift 2 ;;
    --worktree) worktree=1; shift ;;
    *) die "unknown option '$1'" ;;
  esac
done
[ -n "$base" ] || base=$(profile_get base_branch)
[ -n "$base" ] || base=main

report() { # report <result> <reason> <files> <output>
  printf 'result=%s\ncheck=%s\nreason=%s\nfiles=%s\n---\n' "$1" "$check" "$2" "$3"
  [ -n "$4" ] && printf '%s\n' "$4"
  case "$1" in PASS) exit 0 ;; FAIL) exit 1 ;; *) exit 2 ;; esac
}

if [ "$check" = complexity ]; then key=cmd_complexity; else key=cmd_dep_check; fi
cmd=$(profile_get "$key")
[ -n "$cmd" ] || report NOT-EVALUATED "no $key in architectures/_project.md" "" ""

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
