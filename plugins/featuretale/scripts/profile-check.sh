#!/usr/bin/env sh
# featuretale profile-check.sh: is architectures/_project.md present, current and complete?
#
# Every gate takes its commands from the profile, so a stale profile quietly corrupts all of
# them. Checks:
#   - featuretale_version matches the installed plugin version
#   - keys added in later plugin versions are present (coverage_detail, ac_test_level)
#   - ac_test_level and auto_invoke have valid values
#   - no {{template}} placeholders are left in the front matter
#   - `updated:` is not older than the last commit touching a manifest, lockfile, CI or test config
#
# Usage: profile-check.sh
# Output: "OK" or one "WARN: ..." line per problem. Exit codes: 0 ok, 1 warnings, 2 no profile.

set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
PLUGIN_ROOT=${CLAUDE_PLUGIN_ROOT:-$(dirname -- "$SCRIPT_DIR")}

git rev-parse --git-dir >/dev/null 2>&1 || { echo "not a git repository" >&2; exit 2; }
ROOT=$(git rev-parse --show-toplevel)
PROFILE="$ROOT/architectures/_project.md"
[ -f "$PROFILE" ] || { echo "MISSING: architectures/_project.md (run /flow-setup)"; exit 2; }

fm() { # all front matter lines
  awk '{ sub(/\r$/, "") } NR == 1 { if ($0 != "---") exit; next } $0 == "---" { exit } { print }' "$PROFILE"
}
get() {
  fm | awk -v k="$1" 'index($0, k ":") == 1 {
      v = substr($0, length(k) + 2)
      sub(/[ \t]+#.*$/, "", v); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v)
      if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
      print v; exit }'
}
has() { fm | grep -q "^$1:"; }

warns=0
warn() { printf 'WARN: %s\n' "$*"; warns=$((warns + 1)); }

# 1. plugin version drift
installed=$(sed -n 's/.*"version"[ \t]*:[ \t]*"\([^"]*\)".*/\1/p' "$PLUGIN_ROOT/.claude-plugin/plugin.json" 2>/dev/null | head -n 1)
profile_v=$(get featuretale_version)
if [ -n "$installed" ] && [ "$profile_v" != "$installed" ]; then
  warn "profile written by featuretale ${profile_v:-unknown}, installed plugin is $installed; run /flow-setup --refresh"
fi

# 2. keys from later versions
for k in coverage_detail ac_test_level; do
  has "$k" || warn "profile has no '$k' key (profile is out of date); run /flow-setup --refresh"
done

# 3. valid ac_test_level
lvl=$(get ac_test_level)
case "$lvl" in
  ""|e2e|integration|unit-mocked) ;;
  *) warn "ac_test_level '$lvl' is not one of e2e, integration, unit-mocked" ;;
esac

# 3b. valid auto_invoke
ai=$(get auto_invoke)
case "$ai" in
  ""|confirm|suggest|off) ;;
  *) warn "auto_invoke '$ai' is not one of confirm, suggest, off" ;;
esac

# 3c. complexity_max is a number
cm=$(get complexity_max)
case "$cm" in
  ""|*[!0-9]*) [ -z "$cm" ] || warn "complexity_max '$cm' is not a whole number" ;;
esac

# 3d. load-test numbers
for k in loadtest_max_users loadtest_monitor_every; do
  v=$(get "$k")
  case "$v" in ""|*[!0-9]*) [ -z "$v" ] || warn "$k '$v' is not a whole number" ;; esac
done

# 4. leftover template placeholders
# (comment lines and Go-template values such as docker's {{.Name}} are not placeholders)
ph=$(fm | awk '!/^[ \t]*#/ { l = $0; gsub(/[{][{][.][^}]*[}][}]/, "", l); if (index(l, "{{")) printf "%d ", NR }')
[ -z "$ph" ] || warn "template placeholders left in the front matter (lines: $ph); fill or empty them"

# 5. staleness against build/test/CI files
updated=$(get updated)
if printf '%s\n' "$updated" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'; then
  last=$(cd "$ROOT" && git log -1 --format='%cs %h %s' -- \
    ':(glob)**/package.json' ':(glob)**/package-lock.json' ':(glob)**/pnpm-lock.yaml' ':(glob)**/yarn.lock' \
    ':(glob)**/pubspec.yaml' ':(glob)**/pubspec.lock' ':(glob)**/go.mod' ':(glob)**/pyproject.toml' \
    ':(glob)**/requirements*.txt' ':(glob)**/pom.xml' ':(glob)**/build.gradle*' ':(glob)**/Cargo.toml' \
    ':(glob)**/Gemfile' ':(glob)**/composer.json' ':(glob)**/Makefile' \
    ':(glob)**/jest.config.*' ':(glob)**/vitest.config.*' ':(glob)**/pytest.ini' ':(glob)**/tox.ini' \
    '.gitlab-ci.yml' ':(glob).github/workflows/**' 2>/dev/null || true)
  if [ -n "$last" ]; then
    d=${last%% *}
    if [ "$d" \> "$updated" ]; then
      warn "profile updated $updated, but build/test/CI files changed on $d (${last#* }); commands may be stale, run /flow-setup --refresh"
    fi
  fi
else
  warn "profile has no valid 'updated: YYYY-MM-DD' date"
fi

[ "$warns" -eq 0 ] && { echo OK; exit 0; }
exit 1
