#!/usr/bin/env sh
# featuretale ac-coverage.sh: does every acceptance criterion have a named test?
#
# Collects the AC ids (AC-1, AC-2, ...) defined in a spec (brd.md or mini-spec.md) and looks
# for a test named after each one ("AC-3: ...") in the repo's test files, tracked or untracked.
# This checks that the tests EXIST; whether they PASS comes from the test run.
#
# Usage:
#   ac-coverage.sh <spec-file>            AC ids from brd.md / mini-spec.md, UX ids from ux.md
#   ac-coverage.sh --bug <id>             a test named "BUG-<id>: ..." exists
#
# Test files: the paths in test_paths (space separated) in architectures/_project.md, else any
# file whose path looks like a test in any common stack (test/, tests/, __tests__/, spec/,
# e2e/, integration_test/, MyApp.Tests/, *.test.*, *.spec.*, *_test.*, *_spec.*, test_*.py,
# FooTest.java, FooTests.cs, FooSpec.scala, FooIT.java). architectures/ is never searched.
#
# Output: key=value lines (result, level, found, total, missing), then "---" and one
# "<id><TAB>found|missing<TAB>file:line[,file:line]" row per id.
# result is PASS, FAIL or NOT-EVALUATED. Exit codes: 0 PASS, 1 FAIL, 2 NOT-EVALUATED, 64 usage.

set -eu

die() { printf 'ac-coverage.sh: %s\n' "$*" >&2; exit 64; }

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

[ $# -ge 1 ] || die "usage: ac-coverage.sh <spec-file> | --bug <id>"
ids=""
case "$1" in
  --bug)
    [ $# -ge 2 ] || die "--bug needs an id"
    ids="BUG-$2" ;;
  -h|--help) sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *)
    spec=$1
    [ -f "$spec" ] || die "spec not found: $spec"
    ids=$(grep -oE '(AC|UX)-[0-9]+' "$spec" | sort -t- -k1,1 -k2,2n -u | tr '\n' ' ') ;;
esac

level=$(profile_get ac_test_level)
if [ -z "$(printf '%s' "$ids" | tr -d ' ')" ]; then
  printf 'result=NOT-EVALUATED\nlevel=%s\nfound=0\ntotal=0\nmissing=\nreason=no AC or UX ids (AC-n, UX-n) found in %s\n---\n' "${level:-unset}" "${spec:-spec}"
  exit 2
fi

hits=$(mktemp 2>/dev/null || printf '%s/featuretale-ac.%s' "${TMPDIR:-/tmp}" "$$")
trap 'rm -f "$hits"' EXIT INT TERM
paths=$(profile_get test_paths)
cd "$ROOT"
# One pass over the repo: every "AC-n:" / "UX-n:" / "BUG-x:" occurrence with file and line.
# shellcheck disable=SC2086
git grep --untracked -n -I -o -E '((AC|UX)-[0-9]+|BUG-[A-Za-z0-9-]+):' -- ${paths:-.} ':!architectures' 2>/dev/null \
  | awk -v custom="${paths:+1}" '
      # Test files across stacks: test/ tests/ __tests__/ spec/ e2e/ integration_test/ folders,
      # *.test.* *.spec.* *_test.* *_spec.* test_*.py, FooTest(s).java/.kt/.cs/.swift/.php,
      # FooSpec.scala, MyApp.Tests/ (.NET) and Tests/ (Swift).
      function is_test(p,   l) {
        l = tolower(p)
        if (l ~ /(^|\/)(test|tests|__tests__|spec|specs|e2e|integration_test|androidtest)\//) return 1
        if (l ~ /(^|\/)[^\/]+\.tests?\//) return 1
        if (l ~ /[._-](test|tests|spec)\.[a-z0-9]+$/) return 1
        if (l ~ /(^|\/)test_[^\/]+\.py$/) return 1
        if (p ~ /[a-z0-9](Test|Tests|Spec|IT)\.[A-Za-z0-9]+$/) return 1
        return 0
      }
      {
        # file:line:match (file may contain ":" on Windows drive-less paths; git grep is relative)
        n = split($0, a, ":"); id = a[n - 1]; line = a[n - 2]
        f = a[1]; for (i = 2; i <= n - 3; i++) f = f ":" a[i]
        if (!custom && !is_test(f)) next
        print id "\t" f ":" line
      }' > "$hits" || true

awk -F '\t' -v ids="$ids" -v level="${level:-unset}" '
  { loc[$1] = (loc[$1] == "" ? "" : loc[$1] ",") $2 }
  END {
    n = split(ids, want, " "); F = 0; T = 0; miss = ""
    for (i = 1; i <= n; i++) { if (want[i] == "") continue; T++; if (want[i] in loc) F++; else miss = miss (miss == "" ? "" : ",") want[i] }
    res = (F == T) ? "PASS" : "FAIL"
    printf "result=%s\nlevel=%s\nfound=%d\ntotal=%d\nmissing=%s\nreason=\n---\n", res, level, F, T, miss
    for (i = 1; i <= n; i++) { if (want[i] == "") continue; printf "%s\t%s\t%s\n", want[i], (want[i] in loc) ? "found" : "missing", loc[want[i]] }
    exit (res == "PASS") ? 0 : 1
  }' "$hits"
