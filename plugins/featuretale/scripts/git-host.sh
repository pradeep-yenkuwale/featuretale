#!/usr/bin/env sh
# featuretale git-host.sh: GitHub vs GitLab wording and CLI.
#
# Usage:
#   git-host.sh host        github | gitlab | unknown
#                           (git_host in architectures/_project.md wins over the remote URL)
#   git-host.sh cli         gh | glab | none
#   git-host.sh term        PR | MR
#   git-host.sh term-long   pull request | merge request
#   git-host.sh base        base branch (_project.md base_branch, else origin HEAD, else main)
#   git-host.sh check       is the CLI installed and logged in? (exit 1 if not; informational only)
#   git-host.sh info        all of the above as key=value lines
#   git-host.sh pr-command <title> <body-file> [base]
#                           PRINTS the command to open the PR/MR. It never runs it: the developer
#                           confirms and runs it (opening PRs/MRs automatically is out of scope for v1).

set -eu

die() { printf 'git-host.sh: %s\n' "$*" >&2; exit 1; }

root() { git rev-parse --show-toplevel 2>/dev/null || pwd; }
profile() { printf '%s/architectures/_project.md\n' "$(root)"; }

profile_get() { # profile_get <key>: top-level key from _project.md front matter
  p=$(profile)
  [ -f "$p" ] || return 0
  awk -v k="$1" '
    { sub(/\r$/, "") }
    NR == 1 { if ($0 != "---") exit; next }
    $0 == "---" { exit }
    index($0, k ":") == 1 {
      v = substr($0, length(k) + 2)
      sub(/[ \t]+#.*$/, "", v); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v)
      if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
      print v; exit
    }' "$p"
}

detect_host() {
  h=$(profile_get git_host)
  case "$h" in github|gitlab) printf '%s\n' "$h"; return ;; esac
  url=$(git remote get-url origin 2>/dev/null || true)
  case "$url" in
    *github*) echo github ;;
    *gitlab*) echo gitlab ;;
    *) echo unknown ;;
  esac
}

detect_base() {
  b=$(profile_get base_branch)
  if [ -n "$b" ]; then printf '%s\n' "$b"; return; fi
  b=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)
  if [ -n "$b" ]; then printf '%s\n' "${b#origin/}"; return; fi
  echo main
}

host=$(detect_host)
case "$host" in
  github) cli=gh;   term=PR; term_long="pull request" ;;
  gitlab) cli=glab; term=MR; term_long="merge request" ;;
  *)      cli=none; term=PR; term_long="pull request" ;;
esac

case "${1:-info}" in
  host) echo "$host" ;;
  cli) echo "$cli" ;;
  term) echo "$term" ;;
  term-long) echo "$term_long" ;;
  base) detect_base ;;
  check)
    [ "$cli" != none ] || { echo "unknown git host; set git_host in architectures/_project.md"; exit 1; }
    command -v "$cli" >/dev/null 2>&1 || { echo "$cli is not installed"; exit 1; }
    if "$cli" auth status >/dev/null 2>&1; then echo "$cli ready"; else echo "$cli installed but not logged in (run: $cli auth login)"; exit 1; fi ;;
  info)
    printf 'host=%s\ncli=%s\nterm=%s\nterm_long=%s\nbase=%s\nremote=%s\n' \
      "$host" "$cli" "$term" "$term_long" "$(detect_base)" "$(git remote get-url origin 2>/dev/null || echo none)" ;;
  pr-command)
    [ $# -ge 3 ] || die "usage: git-host.sh pr-command <title> <body-file> [base]"
    title=$2; body=$3; base=${4:-$(detect_base)}
    head=$(git rev-parse --abbrev-ref HEAD)
    qt=$(printf '%s' "$title" | sed "s/'/'\\\\''/g")
    case "$host" in
      github) printf "gh pr create --base '%s' --head '%s' --title '%s' --body-file '%s'\n" "$base" "$head" "$qt" "$body" ;;
      gitlab) printf "glab mr create --target-branch '%s' --source-branch '%s' --title '%s' --description \"\$(cat '%s')\"\n" "$base" "$head" "$qt" "$body" ;;
      *) die "unknown git host; set git_host in architectures/_project.md" ;;
    esac ;;
  -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//' ;;
  *) die "unknown command '$1'" ;;
esac
