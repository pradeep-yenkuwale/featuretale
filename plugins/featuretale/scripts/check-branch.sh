#!/usr/bin/env sh
# featuretale check-branch.sh: branch and slug rules.
#
# Usage:
#   check-branch.sh [branch]                 Parse a branch (default: current). Prints
#                                            "feature<TAB><slug>" or "bugfix<TAB><id><TAB><slug>".
#                                            Exit 1 if it matches neither feature/<slug> nor bugfix/<id>-<slug>.
#   check-branch.sh --list                   Local feature/* and bugfix/* branches:
#                                            "<kind><TAB><branch><TAB><slug or id-slug>"
#   check-branch.sh --slug <slug> [--kind feature|bugfix|small-change]
#                                            Validate a slug. Features and small changes: kebab-case,
#                                            3-5 words, no ticket number. Bugfix slugs: 2-6 words.
#   check-branch.sh --clean                  Exit 0 if the working tree is clean, else 1 and list changes.
#   check-branch.sh --exists <branch>        Exit 0 if a local or remote branch with that name exists.

set -eu

die() { printf 'check-branch.sh: %s\n' "$*" >&2; exit 1; }

parse_branch() {
  b=$1
  case "$b" in
    feature/*)
      slug=${b#feature/}
      if printf '%s\n' "$slug" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$'; then
        printf 'feature\t%s\n' "$slug"; return 0
      fi ;;
    bugfix/*)
      rest=${b#bugfix/}
      id=$(printf '%s\n' "$rest" | sed -n -E 's/^(([A-Za-z][A-Za-z0-9]*-)?[0-9]+)-([a-z0-9]+(-[a-z0-9]+)*)$/\1/p')
      if [ -n "$id" ]; then
        slug=${rest#"$id"-}
        printf 'bugfix\t%s\t%s\n' "$id" "$slug"; return 0
      fi ;;
  esac
  return 1
}

check_slug() {
  slug=$1; kind=${2:-feature}
  printf '%s\n' "$slug" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' \
    || die "slug '$slug' must be kebab-case: lowercase letters, digits and single hyphens"
  words=$(printf '%s\n' "$slug" | awk -F '-' '{ print NF }')
  case "$kind" in
    bugfix) min=2; max=6 ;;
    *)      min=3; max=5 ;;
  esac
  [ "$words" -ge "$min" ] && [ "$words" -le "$max" ] \
    || die "slug '$slug' has $words words; $kind slugs need $min-$max"
  if [ "$kind" != bugfix ] && printf '%s\n' "$slug" | grep -Eq '(^|-)([a-z]+-)?[0-9]{2,}(-|$)'; then
    die "slug '$slug' looks like it contains a ticket number; keep tickets in the tracker's ticket field"
  fi
  printf 'ok\t%s\n' "$slug"
}

case "${1:-}" in
  --list)
    git rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository"
    git for-each-ref --format='%(refname:short)' refs/heads/feature refs/heads/bugfix | while IFS= read -r b; do
      if out=$(parse_branch "$b"); then
        kind=$(printf '%s' "$out" | cut -f1)
        printf '%s\t%s\t%s\n' "$kind" "$b" "${b#*/}"
      fi
    done ;;
  --slug)
    [ $# -ge 2 ] || die "usage: check-branch.sh --slug <slug> [--kind feature|bugfix|small-change]"
    kind=feature
    [ "${3:-}" = "--kind" ] && kind=${4:-feature}
    check_slug "$2" "$kind" ;;
  --clean)
    changes=$(git status --porcelain 2>/dev/null) || die "not a git repository"
    if [ -n "$changes" ]; then printf '%s\n' "$changes"; exit 1; fi
    printf 'clean\n' ;;
  --exists)
    [ $# -ge 2 ] || die "usage: check-branch.sh --exists <branch>"
    git show-ref --verify --quiet "refs/heads/$2" && { printf 'local\n'; exit 0; }
    if git for-each-ref --format='%(refname)' refs/remotes | grep -Eq "^refs/remotes/[^/]+/$2\$"; then
      printf 'remote\n'; exit 0
    fi
    exit 1 ;;
  -h|--help)
    sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//' ;;
  *)
    b=${1:-}
    if [ -z "$b" ]; then
      b=$(git rev-parse --abbrev-ref HEAD 2>/dev/null) || die "not a git repository"
    fi
    parse_branch "$b" || { printf 'check-branch.sh: %s is not feature/<slug> or bugfix/<id>-<slug>\n' "$b" >&2; exit 1; } ;;
esac
