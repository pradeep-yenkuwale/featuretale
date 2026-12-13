#!/usr/bin/env sh
# featuretale find-features.sh: list features across local and remote feature/* branches.
#
# Feature folders live only on their feature/<slug> branch until merge, so this reads
# architectures/<slug>/tracker.md from each branch with `git show`, not from the checkout.
# The checked-out branch is read from the working tree (it may have uncommitted updates),
# and trackers already merged into the current checkout are listed too.
#
# Usage:
#   find-features.sh [--planned] [--slug <slug>] [--fetch] [--format table|tsv]
#     --planned   only features whose plan is approved (what /feature-build can work on)
#     --slug      only that feature
#     --fetch     run `git fetch --prune` first (network); default is no fetch
#     --format    table (default) or tsv
#
# TSV columns: slug, branch, source, kind, current_stage, plan, tasks, blocked, stale

set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
TRACKER="$SCRIPT_DIR/tracker.sh"

die() { printf 'find-features.sh: %s\n' "$*" >&2; exit 1; }

planned=0; only=""; fetch=0; format=table
while [ $# -gt 0 ]; do
  case "$1" in
    --planned) planned=1; shift ;;
    --slug) [ $# -ge 2 ] || die "--slug needs a value"; only=$2; shift 2 ;;
    --fetch) fetch=1; shift ;;
    --format) [ $# -ge 2 ] || die "--format needs a value"; format=$2; shift 2 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option '$1'" ;;
  esac
done

git rev-parse --git-dir >/dev/null 2>&1 || die "not a git repository"
ROOT=$(git rev-parse --show-toplevel)
[ "$fetch" = 1 ] && git fetch --quiet --prune 2>/dev/null || true

current=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
tmp=$(mktemp 2>/dev/null || printf '%s/featuretale-ff.%s' "${TMPDIR:-/tmp}" "$$")
rows=$(mktemp 2>/dev/null || printf '%s/featuretale-ffr.%s' "${TMPDIR:-/tmp}" "$$")
trap 'rm -f "$tmp" "$rows"' EXIT INT TERM
seen=" "

emit() { # emit <slug> <branch> <source> <tracker-file>
  slug=$1; branch=$2; source=$3; f=$4
  g() { sh "$TRACKER" get - "$1" < "$f" 2>/dev/null || true; }
  stage=$(g current_stage); plan=$(g plan)
  tasks="$(g execution.tasks_done)/$(g execution.tasks_total)"
  blocked=$(sh "$TRACKER" tasks - --status blocked < "$f" 2>/dev/null | awk 'END { print NR }')
  stale=""
  for s in brd ux hld lld plan execution loadtest review; do
    [ "$(g "$s")" = stale ] && stale="$stale${stale:+,}$s"
  done
  [ "$planned" = 1 ] && [ "$plan" != approved ] && return 0
  printf '%s\t%s\t%s\tfeature\t%s\t%s\t%s\t%s\t%s\n' "$slug" "$branch" "$source" "${stage:-?}" "${plan:-?}" "$tasks" "$blocked" "${stale:--}" >> "$rows"
}

emit_small() { # emit_small <slug> <branch> <source> <mini-spec-file>
  st=$(awk '{ sub(/\r$/, "") } NR == 1 && $0 != "---" { exit } NR > 1 && $0 == "---" { exit } /^status:/ { sub(/^status:[ \t]*/, ""); print; exit }' "$4")
  [ "$planned" = 1 ] && return 0
  printf '%s\t%s\t%s\tsmall-change\t%s\t-\t-\t-\t-\n' "$1" "$2" "$3" "${st:-?}" >> "$rows"
}

consider() { # consider <branch> <ref-or-WORKTREE> <source>
  branch=$1; ref=$2; source=$3
  slug=${branch#*feature/}
  [ -n "$only" ] && [ "$slug" != "$only" ] && return 0
  case "$seen" in *" $slug "*) return 0 ;; esac
  if [ "$ref" = WORKTREE ]; then
    if [ -f "$ROOT/architectures/$slug/tracker.md" ]; then
      cp "$ROOT/architectures/$slug/tracker.md" "$tmp"; emit "$slug" "$branch" "$source" "$tmp"; seen="$seen$slug "; return 0
    fi
    if [ -f "$ROOT/architectures/small-changes/$slug/mini-spec.md" ]; then
      emit_small "$slug" "$branch" "$source" "$ROOT/architectures/small-changes/$slug/mini-spec.md"; seen="$seen$slug "; return 0
    fi
    return 0
  fi
  if git show "$ref:architectures/$slug/tracker.md" > "$tmp" 2>/dev/null; then
    emit "$slug" "$branch" "$source" "$tmp"; seen="$seen$slug "; return 0
  fi
  if git show "$ref:architectures/small-changes/$slug/mini-spec.md" > "$tmp" 2>/dev/null; then
    emit_small "$slug" "$branch" "$source" "$tmp"; seen="$seen$slug "
  fi
  return 0
}

# 1. checked-out feature branch, from the working tree
case "$current" in feature/*) consider "$current" WORKTREE worktree ;; esac

# 2. local feature/* branches, then 3. remote ones not seen locally
refs=$(git for-each-ref --format='%(refname)' refs/heads/feature refs/remotes)
for r in $refs; do
  case "$r" in
    refs/heads/feature/*) consider "${r#refs/heads/}" "$r" local ;;
  esac
done
for r in $refs; do
  case "$r" in
    refs/remotes/*/HEAD) ;;
    refs/remotes/*/feature/*)
      short=${r#refs/remotes/}; remote=${short%%/*}; branch=${short#"$remote"/}
      consider "$branch" "$r" "remote:$remote" ;;
  esac
done

# 4. trackers already merged into the current checkout (e.g. done features on main)
if [ -d "$ROOT/architectures" ]; then
  for d in "$ROOT"/architectures/*/; do
    [ -f "$d/tracker.md" ] || continue
    slug=$(basename "$d")
    case "$slug" in _*|small-changes|bugfixes) continue ;; esac
    [ -n "$only" ] && [ "$slug" != "$only" ] && continue
    case "$seen" in *" $slug "*) continue ;; esac
    cp "$d/tracker.md" "$tmp"; emit "$slug" "$current" "checkout" "$tmp"; seen="$seen$slug "
  done
fi

if [ ! -s "$rows" ]; then
  if [ "$planned" = 1 ]; then echo "No features with an approved plan were found on feature/* branches." >&2
  else echo "No featuretale features found on local or remote feature/* branches." >&2; fi
  exit 0
fi

if [ "$format" = tsv ]; then cat "$rows"; exit 0; fi
awk -F '\t' '
  BEGIN { split("SLUG BRANCH SOURCE KIND STAGE PLAN TASKS BLOCKED STALE", h, " "); for (i = 1; i <= 9; i++) { hdr[i] = h[i]; w[i] = length(h[i]) } }
  { n++; for (i = 1; i <= 9; i++) { cell[n, i] = $i; if (length($i) > w[i]) w[i] = length($i) } }
  END {
    for (i = 1; i <= 9; i++) printf "%-" w[i] "s%s", hdr[i], (i < 9 ? "  " : "\n")
    for (r = 1; r <= n; r++) for (i = 1; i <= 9; i++) printf "%-" w[i] "s%s", cell[r, i], (i < 9 ? "  " : "\n")
  }' "$rows"
