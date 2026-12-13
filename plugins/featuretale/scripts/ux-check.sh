#!/usr/bin/env sh
# featuretale ux-check.sh: does a UX spec hold together with its low-fi mockups?
#
# Reads the Screens table (ID SC<n>, Mockup, States) and the UX criteria table (ID UX-<n>,
# Screens) of a ux.md (/feature-ux) or ux-design.md (/product-ux) and checks:
#   - at least one screen, and every screen lists the "default" state
#   - every screen's mockup file exists (path relative to the spec)
#   - every listed state is in that mockup as data-state="<state>"
#   - mockups load nothing from the network (no http(s) src, href, url() or @import), so
#     they open offline and leak nothing
#   - every UX-n criterion names screens that exist, and every screen has a criterion
#     (feature level; --product skips the criteria checks)
#   - HTML files in the mockup folder that no screen lists
#
# Usage: ux-check.sh <ux.md | ux-design.md> [--product]
# Output: result=PASS|FAIL|NOT-EVALUATED, counts, then "---" and one finding per line
# (kind<TAB>id<TAB>message). Exit codes: 0 PASS, 1 FAIL, 2 NOT-EVALUATED, 64 usage.

set -eu

die() { printf 'ux-check.sh: %s\n' "$*" >&2; exit 64; }
[ $# -ge 1 ] || die "usage: ux-check.sh <ux.md> [--product]"
case "$1" in -h|--help) sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac
spec=$1; product=0
[ "${2:-}" = --product ] && product=1
[ -f "$spec" ] || die "spec not found: $spec"
dir=$(CDPATH='' cd -- "$(dirname -- "$spec")" && pwd)

# One row per screen and criterion: kind<TAB>id<TAB>field...
rows=$(awk '
  function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); gsub(/`/, "", s); return s }
  function col(re,   i) { for (i = 1; i <= hn; i++) if (H[i] ~ re) return c[i]; return "" }
  { sub(/\r$/, "") }
  !/^[ \t]*\|/ { hdr = 0; next }
  { n = split($0, raw, "|"); nc = 0; for (i = 2; i < n; i++) c[++nc] = trim(raw[i]) }
  !hdr { hdr = 1; hn = nc; for (i = 1; i <= nc; i++) H[i] = tolower(c[i]); next }
  c[1] ~ /^:?-+:?$/ || H[1] != "id" { next }
  c[1] ~ /^SC[0-9]+$/ { printf "screen\t%s\t%s\t%s\n", c[1], col("mockup"), col("state") }
  c[1] ~ /^UX-[0-9]+$/ { printf "criterion\t%s\t%s\n", c[1], col("screen") }
' "$spec")

screens=$(printf '%s\n' "$rows" | awk -F '\t' '$1 == "screen"' | awk 'END { print NR }')
crit=$(printf '%s\n' "$rows" | awk -F '\t' '$1 == "criterion"' | awk 'END { print NR }')
if [ "$screens" = 0 ]; then
  printf 'result=NOT-EVALUATED\nreason=no screens (SC1, SC2... in a Screens table with an ID column) in %s\n' "$spec"
  exit 2
fi

finds=""
add() { finds="$finds$1	$2	$3
"; }
listed=" "

ids=" $(printf '%s\n' "$rows" | awk -F '\t' '$1 == "screen" { printf "%s ", $2 }')"
tab=$(printf '\t')
while IFS="$tab" read -r kind id mock states; do
  [ "$kind" = screen ] || continue
  st=$(printf '%s' "$states" | tr 'A-Z' 'a-z' | tr ',;/' '   ')
  case " $st " in *" default "*) ;; *) add state "$id" "States must include default (got: ${states:-none})" ;; esac
  if [ -z "$mock" ] || [ "$mock" = "-" ]; then add mockup "$id" "no mockup file"; continue; fi
  f="$dir/$mock"
  listed="$listed$(CDPATH='' cd -- "$(dirname -- "$f")" 2>/dev/null && pwd)/$(basename -- "$f") "
  if [ ! -f "$f" ]; then add mockup "$id" "mockup $mock does not exist"; continue; fi
  for s in $st; do
    grep -q "data-state=[\"']$s[\"']" "$f" || add state "$id" "state '$s' is not in $mock (data-state=\"$s\")"
  done
  if grep -Eiq "(src|href)=[\"']?https?:|url\([\"']?https?:|@import[^;]*https?:" "$f"; then
    add offline "$id" "$mock loads from the network; inline everything so it opens offline"
  fi
done <<EOF
$rows
EOF

if [ "$product" = 0 ]; then
  [ "$crit" != 0 ] || add criteria "-" "no UX criteria (UX-1, UX-2... in a table with an ID column)"
  covered=" "
  while IFS="$tab" read -r kind id scr; do
    [ "$kind" = criterion ] || continue
    refs=$(printf '%s' "$scr" | grep -oE 'SC[0-9]+' || true)
    [ -n "$refs" ] || add criteria "$id" "names no screen (SC<n>)"
    for r in $refs; do
      case "$ids" in *" $r "*) covered="$covered$r " ;; *) add unknown "$id" "screen $r is not in the Screens table" ;; esac
    done
  done <<EOF
$rows
EOF
  for s in $ids; do
    case "$covered" in *" $s "*) ;; *) add uncovered "$s" "screen has no UX criterion" ;; esac
  done
fi

# HTML mockups no screen lists (index.html is the gallery page).
for d in $(printf '%s\n' "$rows" | awk -F '\t' '$1 == "screen" && $3 != "" && $3 != "-" { print $3 }' | sed 's|/[^/]*$||' | sort -u); do
  [ -d "$dir/$d" ] || continue
  for h in "$dir/$d"/*.html; do
    [ -f "$h" ] || continue
    [ "$(basename -- "$h")" = index.html ] && continue
    full="$(CDPATH='' cd -- "$(dirname -- "$h")" && pwd)/$(basename -- "$h")"
    case "$listed" in *" $full "*) ;; *) add orphan "-" "$d/$(basename -- "$h") is not listed in the Screens table" ;; esac
  done
done

n=$(printf '%s' "$finds" | awk 'NF { c++ } END { print c + 0 }')
if [ "$n" = 0 ]; then
  printf 'result=PASS\nscreens=%s\ncriteria=%s\n' "$screens" "$crit"
  exit 0
fi
printf 'result=FAIL\nscreens=%s\ncriteria=%s\nfindings=%s\n---\n%s' "$screens" "$crit" "$n" "$finds"
exit 1
