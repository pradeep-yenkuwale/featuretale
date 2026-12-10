#!/usr/bin/env sh
# featuretale changed-coverage.sh: line coverage of the lines a branch changed.
#
# Joins `git diff -U0` with a per-line coverage file and reports the share of changed,
# executable lines that tests hit. Formats (detected from the file's content):
#   lcov       SF:/DA: records (jest, vitest, c8, pytest-cov, flutter, cargo llvm-cov, ...)
#   cobertura  <class filename=...><line number= hits=> (coverlet, pytest-cov --cov-report=xml,
#              PHPUnit, cargo llvm-cov --cobertura, gocover-cobertura, simplecov-cobertura, ...)
#   jacoco     <package name=><sourcefile name=><line nr= ci=> (JaCoCo for Java/Kotlin) Lines without a DA record (comments, types, blank) are not
# executable and are ignored. Changed files absent from the lcov file are listed as
# "unmeasured", never counted as covered.
#
# Usage:
#   changed-coverage.sh [--lcov <file>] [--base <branch>] [--gate <pct>] [--worktree]
#     --lcov      coverage file, any format above (default: coverage_detail in _project.md)
#     --base      base branch (default: base_branch in _project.md, else main)
#     --gate      required percentage (default: gate_changed_line_coverage in _project.md)
#     --worktree  include uncommitted changes to tracked files (diff merge-base..worktree)
#
# Output: key=value lines (result, covered, total, pct, gate, reason, unmeasured), then
# "---" and one "file<TAB>covered<TAB>total<TAB>pct" row per measured file.
# result is PASS, FAIL or NOT-EVALUATED. Exit codes: 0 PASS, 1 FAIL, 2 NOT-EVALUATED, 64 usage.

set -eu

die() { printf 'changed-coverage.sh: %s\n' "$*" >&2; exit 64; }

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

lcov=""; base=""; gate=""; worktree=0
while [ $# -gt 0 ]; do
  case "$1" in
    --lcov) [ $# -ge 2 ] || die "--lcov needs a file"; lcov=$2; shift 2 ;;
    --base) [ $# -ge 2 ] || die "--base needs a branch"; base=$2; shift 2 ;;
    --gate) [ $# -ge 2 ] || die "--gate needs a number"; gate=$2; shift 2 ;;
    --worktree) worktree=1; shift ;;
    -h|--help) sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option '$1'" ;;
  esac
done
[ -n "$lcov" ] || lcov=$(profile_get coverage_detail)
[ -n "$base" ] || base=$(profile_get base_branch)
[ -n "$base" ] || base=main
[ -n "$gate" ] || gate=$(profile_get gate_changed_line_coverage)
[ -n "$gate" ] || gate=90
printf '%s\n' "$gate" | grep -Eq '^[0-9]+(\.[0-9]+)?$' || die "gate must be a number, got '$gate'"

not_evaluated() {
  printf 'result=NOT-EVALUATED\ncovered=0\ntotal=0\npct=\ngate=%s\nreason=%s\nunmeasured=\n---\n' "$gate" "$1"
  exit 2
}

[ -n "$lcov" ] || not_evaluated "no lcov file configured (set coverage_detail in architectures/_project.md)"
case "$lcov" in /*|[A-Za-z]:*) ;; *) lcov="$ROOT/$lcov" ;; esac
[ -f "$lcov" ] || not_evaluated "coverage file not found: $lcov (run cmd_coverage first)"

# Normalise Cobertura and JaCoCo XML to lcov records (SF:/DA:) so one join handles all three.
conv=""
if ! grep -q '^SF:' "$lcov" && grep -q '<' "$lcov"; then
  if grep -q '<sourcefile' "$lcov"; then fmt=jacoco
  elif grep -q 'filename=' "$lcov"; then fmt=cobertura
  else fmt=""; fi
  if [ -n "$fmt" ]; then
    conv=$(mktemp 2>/dev/null || printf '%s/featuretale-cv.%s' "${TMPDIR:-/tmp}" "$$")
    trap 'rm -f "$conv"' EXIT INT TERM
    # One record per XML tag (RS = "<"), so minified single-line reports work too.
    awk -v fmt="$fmt" '
      function attr(r, n,   m) {
        if (!match(r, "(^|[[:space:]])" n "=\"[^\"]*\"")) return ""
        m = substr(r, RSTART, RLENGTH); sub(/^[[:space:]]*[^=]*="/, "", m); sub(/"$/, "", m); return m
      }
      BEGIN { RS = "<" }
      fmt == "cobertura" && /^class[[:space:]]/ { f = attr($0, "filename"); if (f != "") print "SF:" f; next }
      fmt == "cobertura" && /^line[[:space:]]/ { n = attr($0, "number"); if (n != "") print "DA:" n "," (attr($0, "hits") + 0); next }
      fmt == "jacoco" && /^package[[:space:]]/ { pk = attr($0, "name"); next }
      fmt == "jacoco" && /^sourcefile[[:space:]]/ { print "SF:" (pk == "" ? "" : pk "/") attr($0, "name"); next }
      fmt == "jacoco" && /^line[[:space:]]/ { n = attr($0, "nr"); if (n != "") print "DA:" n "," (attr($0, "ci") + 0); next }
    ' "$lcov" > "$conv"
    src=$lcov; lcov=$conv
  fi
fi
grep -q '^DA:' "$lcov" || not_evaluated "coverage file has no per-line records (lcov DA, Cobertura <line>, JaCoCo <line>): ${src:-$lcov}"

git rev-parse --verify --quiet "$base" >/dev/null || {
  git rev-parse --verify --quiet "origin/$base" >/dev/null && base="origin/$base" || die "unknown base branch '$base'"
}
mb=$(git merge-base "$base" HEAD) || die "no merge base between $base and HEAD"

changes=$(mktemp 2>/dev/null || printf '%s/featuretale-cc.%s' "${TMPDIR:-/tmp}" "$$")
trap 'rm -f "$changes" ${conv:+"$conv"}' EXIT INT TERM
if [ "$worktree" = 1 ]; then
  git diff -U0 --no-color --no-ext-diff "$mb" -- . > "$changes.diff"
else
  git diff -U0 --no-color --no-ext-diff "$mb" HEAD -- . > "$changes.diff"
fi
awk '
  /^\+\+\+ / { f = substr($0, 5); if (f == "/dev/null") f = ""; else sub(/^b\//, "", f); next }
  /^@@ / {
    if (f == "") next
    if (!match($0, /\+[0-9]+(,[0-9]+)?/)) next
    s = substr($0, RSTART + 1, RLENGTH - 1); n = split(s, p, ",")
    cnt = (n > 1) ? p[2] + 0 : 1
    for (i = 0; i < cnt; i++) print f "\t" (p[1] + i)
  }' "$changes.diff" > "$changes"
rm -f "$changes.diff"
[ -s "$changes" ] || not_evaluated "no added or changed lines between $base and HEAD"

rootlc=$(printf '%s' "$ROOT" | tr '\\' '/' | tr 'A-Z' 'a-z')
set +e
awk -F '\t' -v root="$rootlc" -v gate="$gate" '
  # Test files across stacks (same rules as ac-coverage.sh).
  function is_test(p,   l) {
    l = tolower(p)
    if (l ~ /(^|\/)(test|tests|__tests__|spec|specs|e2e|integration_test|androidtest)\//) return 1
    if (l ~ /(^|\/)[^\/]+\.tests?\//) return 1
    if (l ~ /[._-](test|tests|spec)\.[a-z0-9]+$/) return 1
    if (l ~ /(^|\/)test_[^\/]+\.py$/) return 1
    if (p ~ /[a-z0-9](Test|Tests|Spec|IT)\.[A-Za-z0-9]+$/) return 1
    return 0
  }
  FNR == NR { ch[$1 SUBSEP $2] = 1; cf[$1] = 1; next }
  { sub(/\r$/, "") }
  /^SF:/ {
    p = substr($0, 4); gsub(/\\/, "/", p)
    if (index(tolower(p), root "/") == 1) p = substr(p, length(root) + 2)
    sub(/^\.\//, "", p); cur = p; lf[cur] = 1; next
  }
  /^DA:/ {
    split(substr($0, 4), d, ",")
    k = cur SUBSEP (d[1] + 0); h = d[2] + 0
    if (!(k in hits) || h > hits[k]) hits[k] = h
  }
  END {
    for (f in cf) {
      m = ""
      if (f in lf) m = f
      else for (g in lf) {
        if (length(g) > length(f) && substr(g, length(g) - length(f)) == "/" f) { m = g; break }
        if (length(f) > length(g) && substr(f, length(f) - length(g)) == "/" g) { m = g; break }
      }
      map[f] = m
    }
    for (k in ch) {
      split(k, kk, SUBSEP); f = kk[1]; l = kk[2]
      if (map[f] == "") {
        # Only source files count as "unmeasured"; docs, config, lockfiles and tests are not instrumented.
        if (f !~ /^architectures\// && f !~ /\.(md|txt|json|ya?ml|lock|toml|ini|cfg|xml|html|css|scss|svg|png|jpg)$/ \
            && !is_test(f)) unm[f] = 1
        continue
      }
      hk = map[f] SUBSEP l
      if (!(hk in hits)) continue
      tot[f]++; T++
      if (hits[hk] > 0) { cov[f]++; C++ }
    }
    u = ""; for (f in unm) u = u (u == "" ? "" : ",") f
    if (T == 0) {
      printf "result=NOT-EVALUATED\ncovered=0\ntotal=0\npct=\ngate=%s\nreason=no changed line is executable in the coverage file (only comments/types changed, or changed files are not instrumented)\nunmeasured=%s\n---\n", gate, u
      exit 2
    }
    pct = 100 * C / T
    res = (pct + 0.0001 >= gate + 0) ? "PASS" : "FAIL"
    printf "result=%s\ncovered=%d\ntotal=%d\npct=%.1f\ngate=%s\nreason=\nunmeasured=%s\n---\n", res, C, T, pct, gate, u
    for (f in tot) printf "%s\t%d\t%d\t%.1f\n", f, cov[f], tot[f], 100 * cov[f] / tot[f]
    exit (res == "PASS") ? 0 : 1
  }' "$changes" "$lcov"
rc=$?
set -e
exit $rc
