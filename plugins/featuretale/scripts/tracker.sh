#!/usr/bin/env sh
# featuretale tracker.sh: the only writer of architectures/<slug>/tracker.md status.
#
# Runs on macOS, Linux and Git Bash on Windows with only git, sh, awk, sed.
# The tracker front matter uses a fixed one-line-per-stage flow-mapping layout
# (see skills/_shared/tracker-template.md) so it can be edited safely without
# a YAML library.
#
# Usage:
#   tracker.sh init <slug> --owner <name> [--ticket <id>]
#   tracker.sh get <slug|-> [field]          field: current_stage | feature | branch | ticket | owner
#                                            | <stage> | <stage>.<key>      ("-" reads tracker from stdin)
#   tracker.sh set <slug> <stage> <status> [--by <name>] [--self] [--owner <name>] [--override "<reason>"]
#                                            [--reason "<why>"]   (status skipped: hld or lld only,
#                                            needs --by and --reason; counts as approved for the gates)
#                                            Stage "ux" (after brd, before hld): required when the
#                                            feature has UI. not_needed (no UI) needs --by and --reason
#                                            and counts as approved. Older trackers without a ux line
#                                            read it as not_needed.
#                                            Optional stage "loadtest" (after execution, before review):
#                                            not_started in_progress approved changes_requested skipped stale.
#                                            Review can't start while it is in_progress, changes_requested
#                                            or stale (without --override). Older trackers get the line added.
#   tracker.sh task <slug> <task-id> <status> [--title <text>] [--owner <name>] [--commit <sha>]
#                                            [--reason <text>] [--override "<reason>"]
#   tracker.sh tasks <slug|-> [--status <status>]   (TSV: id, title, owner, status, commit, notes)
#   tracker.sh log <slug> "<message>"
#   tracker.sh stale <slug> --from <stage>
#   tracker.sh close <slug> --by <name> [--override "<reason>"]
#   tracker.sh validate <slug|->
#   tracker.sh red-check <slug|->            Test-first evidence: every done task needs a logged red run,
#                                            "<id> red: <failing tests>" (or "red: not observed (<why>)").
#                                            Prints result=PASS|FAIL|NOT-EVALUATED and one row per
#                                            done task (logged / not-observed / missing); exit 0/1/2.
#   tracker.sh path <slug>
#
# Exit codes: 0 ok, 1 usage or I/O error, 2 gate rejected, 3 validation failed.
#
# Environment: FEATURETALE_REPO_ROOT (default: git toplevel or cwd),
#              FEATURETALE_ARCH_DIR  (default: $FEATURETALE_REPO_ROOT/architectures),
#              FEATURETALE_TODAY     (default: today, YYYY-MM-DD; used by tests).

set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
PLUGIN_ROOT=${CLAUDE_PLUGIN_ROOT:-$(dirname -- "$SCRIPT_DIR")}
TEMPLATE="$PLUGIN_ROOT/skills/_shared/tracker-template.md"

STAGES="brd ux hld lld plan execution review"     # the required chain
ALL_STAGES="brd ux hld lld plan execution loadtest review"   # plus the optional load test
TODAY=${FEATURETALE_TODAY:-$(date +%Y-%m-%d)}

die()  { printf 'tracker.sh: %s\n' "$*" >&2; exit 1; }
gate() { printf 'tracker.sh: GATE: %s\n' "$*" >&2; exit 2; }

repo_root() {
  if [ -n "${FEATURETALE_REPO_ROOT:-}" ]; then printf '%s\n' "$FEATURETALE_REPO_ROOT"; return; fi
  git rev-parse --show-toplevel 2>/dev/null || pwd
}
arch_dir() { printf '%s\n' "${FEATURETALE_ARCH_DIR:-$(repo_root)/architectures}"; }

valid_slug() {
  printf '%s\n' "$1" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || die "invalid slug '$1' (kebab-case, lowercase letters and digits)"
}

tracker_file() { printf '%s/%s/tracker.md\n' "$(arch_dir)" "$1"; }

# Resolve a slug argument (or "-" for stdin) to a readable file path.
TMP_STDIN=""
cleanup() { [ -n "$TMP_STDIN" ] && rm -f "$TMP_STDIN"; return 0; }
trap cleanup EXIT INT TERM
resolve_read() {
  if [ "$1" = "-" ]; then
    TMP_STDIN=$(mktemp 2>/dev/null || printf '%s/featuretale-tracker.%s' "${TMPDIR:-/tmp}" "$$")
    cat > "$TMP_STDIN"
    printf '%s\n' "$TMP_STDIN"
  else
    valid_slug "$1"
    f=$(tracker_file "$1")
    [ -f "$f" ] || die "no tracker at $f (run /feature-brd first, or check the slug)"
    printf '%s\n' "$f"
  fi
}
resolve_write() {
  valid_slug "$1"
  f=$(tracker_file "$1")
  [ -f "$f" ] || die "no tracker at $f (run /feature-brd first, or check the slug)"
  printf '%s\n' "$f"
}

stage_index() {
  case "$1" in
    brd) echo 1 ;; ux) echo 2 ;; hld) echo 3 ;; lld) echo 4 ;; plan) echo 5 ;;
    execution) echo 6 ;; loadtest) echo 7 ;; review) echo 8 ;; *) echo 0 ;;
  esac
}
prev_stage() {
  case "$1" in
    ux) echo brd ;; hld) echo ux ;; lld) echo hld ;; plan) echo lld ;;
    execution) echo plan ;; loadtest) echo execution ;; review) echo execution ;; *) echo "" ;;
  esac
}
next_stage() {
  case "$1" in
    brd) echo ux ;; ux) echo hld ;; hld) echo lld ;; lld) echo plan ;; plan) echo execution ;;
    execution) echo review ;; loadtest) echo review ;; review) echo review ;; *) echo "" ;;
  esac
}
valid_statuses() {
  case "$1" in
    brd|plan)         echo "not_started draft in_review approved changes_requested stale" ;;
    hld|lld)          echo "not_started draft in_review approved changes_requested stale skipped" ;;
    ux)               echo "not_started draft in_review approved changes_requested stale not_needed" ;;
    execution)        echo "not_started in_progress done stale" ;;
    review)           echo "not_started in_progress approved changes_requested stale" ;;
    loadtest)         echo "not_started in_progress approved changes_requested skipped stale" ;;
    *)                echo "" ;;
  esac
}
in_list() { # in_list <word> <space separated list>
  for w in $2; do [ "$w" = "$1" ] && return 0; done; return 1
}
# The status the previous stage must have before <stage> may start.
required_prev_status() {
  case "$1" in review|loadtest) echo done ;; *) echo approved ;; esac
}
# prev_ok <have> <need>: a skipped stage (or ux not_needed) satisfies a gate that needs "approved".
prev_ok() { [ "$1" = "$2" ] || { [ "$2" = approved ] && { [ "$1" = skipped ] || [ "$1" = not_needed ]; }; }; }
clean_text() { # strip characters that would break YAML quoting or the markdown table
  printf '%s' "$1" | tr -d '"\\\r\n' | sed 's/|/\//g'
}

# ---------- front matter readers ----------

fm_top_get() { # fm_top_get <file> <key>
  awk -v k="$2" '
    { sub(/\r$/, "") }
    NR == 1 { if ($0 != "---") exit; next }
    $0 == "---" { exit }
    index($0, k ":") == 1 {
      v = substr($0, length(k) + 2)
      sub(/[ \t]+#.*$/, "", v); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v)
      if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
      print v; exit
    }' "$1"
}

fm_stage_get() { # fm_stage_get <file> <stage> <key>
  awk -v st="$2" -v k="$3" '
    { sub(/\r$/, "") }
    NR == 1 { if ($0 != "---") exit; next }
    $0 == "---" { exit }
    $0 ~ ("^  " st ": *[{]") {
      if (match($0, "[{,] *" k ": *(\"[^\"]*\"|[^,}]*)")) {
        v = substr($0, RSTART, RLENGTH)
        sub("^[{,] *" k ": *", "", v); sub(/[ \t]+$/, "", v)
        if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
        print v
      }
      exit
    }' "$1"
}

# Status of a stage; trackers older than the loadtest and ux stages have no line for them.
stage_status() { # stage_status <file> <stage>
  v=$(fm_stage_get "$1" "$2" status)
  if [ -z "$v" ] && [ "$2" = loadtest ]; then v=not_started; fi
  if [ -z "$v" ] && [ "$2" = ux ]; then v=not_needed; fi
  printf '%s\n' "$v"
}

# ---------- front matter writers (atomic: temp file + mv) ----------

replace_file() { # replace_file <file> <tmp>
  mv -f "$2" "$1" || die "could not write $1"
}

fm_top_set() { # fm_top_set <file> <key> <raw-yaml-value>
  tmp="$1.tmp.$$"
  awk -v k="$2" -v v="$3" '
    { sub(/\r$/, "") }
    NR == 1 { infm = ($0 == "---"); print; next }
    infm && $0 == "---" { if (!done) print k ": " v; infm = 0; print; next }
    infm && index($0, k ":") == 1 { print k ": " v; done = 1; next }
    { print }' "$1" > "$tmp"
  replace_file "$1" "$tmp"
}

ensure_loadtest_line() { # older trackers have no loadtest line: add it after execution
  grep -q '^  loadtest: *[{]' "$1" && return 0
  tmp="$1.tmp.$$"
  awk '{ sub(/\r$/, ""); print }
    !done && /^  execution: *[{]/ { print "  loadtest: { status: not_started, owner: \"\", approved_by: \"\", self_approved: false, date: \"\" }"; done = 1 }' "$1" > "$tmp"
  replace_file "$1" "$tmp"
}

ensure_ux_line() { # older trackers have no ux line: add it after brd
  grep -q '^  ux: *[{]' "$1" && return 0
  tmp="$1.tmp.$$"
  awk '{ sub(/\r$/, ""); print }
    !done && /^  brd: *[{]/ { print "  ux: { status: not_needed, owner: \"\", approved_by: \"\", self_approved: false, date: \"\" }"; done = 1 }' "$1" > "$tmp"
  replace_file "$1" "$tmp"
}

fm_stage_set() { # fm_stage_set <file> <stage> <key> <raw-yaml-value>
  [ "$2" = loadtest ] && ensure_loadtest_line "$1"
  [ "$2" = ux ] && ensure_ux_line "$1"
  tmp="$1.tmp.$$"
  awk -v st="$2" -v k="$3" -v v="$4" '
    { sub(/\r$/, "") }
    NR == 1 { infm = ($0 == "---"); print; next }
    infm && $0 == "---" { infm = 0; print; next }
    infm && $0 ~ ("^  " st ": *[{]") {
      if (match($0, "[{,] *" k ": *(\"[^\"]*\"|[^,}]*)")) {
        pre = substr($0, 1, RSTART - 1); m = substr($0, RSTART, RLENGTH); post = substr($0, RSTART + RLENGTH)
        lead = substr(m, 1, 1); sub(/^ +/, "", post)
        $0 = pre lead " " k ": " v (substr(post, 1, 1) == "}" ? " " : "") post
      } else {
        sub(/ *}[ \t]*$/, ", " k ": " v " }")
      }
      found = 1
    }
    { print }
    END { if (!found) exit 4 }' "$1" > "$tmp" || { rm -f "$tmp"; die "stage '$2' not found in $1"; }
  replace_file "$1" "$tmp"
}

# ---------- log ----------

append_log() { # append_log <file> <message>
  msg=$(printf '%s' "$2" | tr -d '\r' | tr '\n' ' ')
  tmp="$1.tmp.$$"
  awk -v line="- $TODAY $msg" '
    { sub(/\r$/, ""); lines[++n] = $0 }
    END {
      start = 0; stop = n
      for (i = 1; i <= n; i++) if (lines[i] ~ /^## Decisions/) { start = i; break }
      if (!start) {
        for (i = 1; i <= n; i++) print lines[i]
        print ""; print "## Decisions & changes log"; print ""; print line; exit
      }
      for (i = start + 1; i <= n; i++) if (lines[i] ~ /^## /) { stop = i - 1; break }
      last = stop
      while (last > start && lines[last] ~ /^[ \t]*$/) last--
      for (i = 1; i <= last; i++) print lines[i]
      if (last == start) print ""
      print line
      for (i = last + 1; i <= n; i++) print lines[i]
    }' "$1" > "$tmp"
  replace_file "$1" "$tmp"
}

# ---------- tasks table ----------

tasks_tsv() { # tasks_tsv <file>: id \t title \t owner \t status \t commit \t notes
  awk '
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    { sub(/\r$/, "") }
    /^## / { insec = ($0 ~ /^## Tasks/); next }
    insec && /^\|/ && $0 !~ /^\| *ID *\|/ && $0 !~ /^\| *-+/ {
      n = split($0, c, "|")
      if (n < 8) next
      printf "%s\t%s\t%s\t%s\t%s\t%s\n", trim(c[2]), trim(c[3]), trim(c[4]), trim(c[5]), trim(c[6]), trim(c[7])
    }' "$1"
}

task_upsert() { # task_upsert <file> <id> <status> <title|""> <owner|""> <commit|""> <notes|""> <notes_set 0/1>
  tmp="$1.tmp.$$"
  awk -v id="$2" -v st="$3" -v title="$4" -v owner="$5" -v commit="$6" -v notes="$7" -v setnotes="$8" '
    function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
    function row(a, b, c, d, e, f) { return "| " a " | " b " | " c " | " d " | " e " | " f " |" }
    { sub(/\r$/, ""); lines[++n] = $0 }
    END {
      insec = 0; lastrow = 0; header = 0; found = 0
      for (i = 1; i <= n; i++) {
        l = lines[i]
        if (l ~ /^## /) { insec = (l ~ /^## Tasks/); if (insec) header = i; continue }
        if (!insec || l !~ /^\|/) continue
        lastrow = i
        if (l ~ /^\| *ID *\|/ || l ~ /^\| *-+/) continue
        k = split(l, c, "|")
        if (k < 8 || trim(c[2]) != id) continue
        t = (title != "") ? title : trim(c[3])
        o = (owner != "") ? owner : trim(c[4])
        m = (commit != "") ? commit : trim(c[6])
        nt = (setnotes == "1") ? notes : trim(c[7])
        lines[i] = row(id, t, o, st, m, nt); found = 1
      }
      if (!found) {
        if (title == "") { print "missing" > "/dev/stderr"; exit 5 }
        if (!header) { print "notasks" > "/dev/stderr"; exit 6 }
        newrow = row(id, title, owner, st, commit, (setnotes == "1") ? notes : "")
        if (!lastrow) {
          for (i = 1; i <= header; i++) print lines[i]
          print ""; print "| ID | Task | Owner | Status | Commit | Notes |"; print "| --- | --- | --- | --- | --- | --- |"; print newrow
          for (i = header + 1; i <= n; i++) if (!(i == header + 1 && lines[i] ~ /^[ \t]*$/)) print lines[i]
          exit
        }
        for (i = 1; i <= lastrow; i++) print lines[i]
        print newrow
        for (i = lastrow + 1; i <= n; i++) print lines[i]
        exit
      }
      for (i = 1; i <= n; i++) print lines[i]
    }' "$1" > "$tmp" || {
      rc=$?; rm -f "$tmp"
      case $rc in
        5) die "task $2 does not exist yet; pass --title to add it" ;;
        6) die "no '## Tasks' section in $1" ;;
        *) die "could not update task $2" ;;
      esac
    }
  replace_file "$1" "$tmp"
}

recount_tasks() { # recount_tasks <file>
  total=$(tasks_tsv "$1" | awk 'END { print NR }')
  done_n=$(tasks_tsv "$1" | awk -F '\t' '$4 == "done" { c++ } END { print c + 0 }')
  fm_stage_set "$1" execution tasks_done "$done_n"
  fm_stage_set "$1" execution tasks_total "$total"
}

# ---------- commands ----------

cmd_init() {
  [ $# -ge 1 ] || die "usage: tracker.sh init <slug> --owner <name> [--ticket <id>]"
  slug=$1; shift; valid_slug "$slug"
  owner=""; ticket=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --owner)  [ $# -ge 2 ] || die "--owner needs a value"; owner=$(clean_text "$2"); shift 2 ;;
      --ticket) [ $# -ge 2 ] || die "--ticket needs a value"; ticket=$(clean_text "$2"); shift 2 ;;
      *) die "unknown option '$1'" ;;
    esac
  done
  [ -n "$owner" ] || die "init needs --owner <name>"
  [ -f "$TEMPLATE" ] || die "template not found: $TEMPLATE"
  f=$(tracker_file "$slug")
  [ -e "$f" ] && die "tracker already exists: $f"
  mkdir -p "$(dirname -- "$f")"
  sed -e "s|{{slug}}|$slug|g" -e "s|{{owner}}|$owner|g" -e "s|{{ticket}}|$ticket|g" -e "s|{{date}}|$TODAY|g" \
    "$TEMPLATE" | tr -d '\r' > "$f"
  printf '%s\n' "$f"
}

cmd_get() {
  [ $# -ge 1 ] || die "usage: tracker.sh get <slug|-> [field]"
  f=$(resolve_read "$1")
  field=${2:-}
  if [ -z "$field" ]; then
    printf 'feature\t%s\n' "$(fm_top_get "$f" feature)"
    printf 'current_stage\t%s\n' "$(fm_top_get "$f" current_stage)"
    for s in $ALL_STAGES; do printf '%s\t%s\n' "$s" "$(stage_status "$f" "$s")"; done
    printf 'tasks\t%s/%s\n' "$(fm_stage_get "$f" execution tasks_done)" "$(fm_stage_get "$f" execution tasks_total)"
    return
  fi
  case "$field" in
    *.*) st=${field%%.*}; key=${field#*.}
         [ "$(stage_index "$st")" -gt 0 ] || die "unknown stage '$st'"
         fm_stage_get "$f" "$st" "$key" ;;
    brd|ux|hld|lld|plan|execution|loadtest|review) stage_status "$f" "$field" ;;
    *) v=$(fm_top_get "$f" "$field"); printf '%s\n' "$v" ;;
  esac
}

cmd_set() {
  [ $# -ge 3 ] || die "usage: tracker.sh set <slug> <stage> <status> [--by <name>] [--self] [--owner <name>] [--override \"<reason>\"]"
  slug=$1; stage=$2; status=$3; shift 3
  by=""; self=false; owner=""; override=""; reason=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --by)       [ $# -ge 2 ] || die "--by needs a value"; by=$(clean_text "$2"); shift 2 ;;
      --reason)   [ $# -ge 2 ] || die "--reason needs a value"; reason=$(clean_text "$2"); shift 2 ;;
      --self)     self=true; shift ;;
      --owner)    [ $# -ge 2 ] || die "--owner needs a value"; owner=$(clean_text "$2"); shift 2 ;;
      --override) [ $# -ge 2 ] || die "--override needs a reason"; override=$(clean_text "$2"); shift 2 ;;
      *) die "unknown option '$1'" ;;
    esac
  done
  [ "$(stage_index "$stage")" -gt 0 ] || die "unknown stage '$stage' (one of: $ALL_STAGES)"
  in_list "$status" "$(valid_statuses "$stage")" || die "invalid status '$status' for $stage (one of: $(valid_statuses "$stage"))"
  f=$(resolve_write "$slug")
  current=$(stage_status "$f" "$stage")

  # Gate 1: the previous stage must be approved (execution: plan approved; review: execution done).
  prev=$(prev_stage "$stage")
  if [ -n "$prev" ] && ! in_list "$status" "not_started stale"; then
    need=$(required_prev_status "$stage")
    have=$(stage_status "$f" "$prev")
    # A NO-GO review or load test moves execution back to in_progress, so its outcome is
    # allowed while that happens; skipping the optional load test is allowed at any time.
    allow=0
    case "$stage:$status" in review:changes_requested|loadtest:changes_requested|loadtest:skipped) allow=1 ;; esac
    if ! prev_ok "$have" "$need" && [ "$allow" = 0 ]; then
      if [ -n "$override" ]; then
        append_log "$f" "OVERRIDE set $stage=$status while $prev=$have (needs $need). Reason: $override"
      else
        gate "$stage cannot move to '$status': $prev is '$have', needs '$need'. Re-run with --override \"<reason>\" to continue anyway."
      fi
    fi
  fi

  # Gate 1b: review waits for a load test that was started: unfinished, found issues, or stale.
  if [ "$stage" = review ] && in_list "$status" "in_progress approved"; then
    lt=$(stage_status "$f" loadtest)
    if in_list "$lt" "in_progress changes_requested stale"; then
      if [ -n "$override" ]; then
        append_log "$f" "OVERRIDE set review=$status while loadtest=$lt. Reason: $override"
      else
        gate "review cannot move to '$status': loadtest is '$lt'. Finish it (/feature-loadtest), skip it with a reason, or re-run with --override \"<reason>\"."
      fi
    fi
  fi

  # Gate 2: approval needs a named human and a stage that has been worked on.
  if [ "$status" = approved ]; then
    [ -n "$by" ] || die "approving $stage needs --by <name> (a person approves; the agent never approves its own work)"
    if [ "$current" = not_started ]; then
      if [ -n "$override" ]; then
        append_log "$f" "OVERRIDE approve $stage from not_started. Reason: $override"
      else
        gate "$stage is not_started; draft it before approving, or pass --override \"<reason>\"."
      fi
    fi
  fi

  # Gate 3b: "no UI" is a decision a person makes and explains, like a skip.
  if [ "$status" = not_needed ]; then
    [ -n "$by" ] || die "ux not_needed needs --by <name> (a person decides the feature has no UI)"
    [ -n "$reason" ] || die "ux not_needed needs --reason \"<why there is no UI>\""
    [ "$current" != approved ] || gate "ux is approved; change it with /feature-change instead."
  fi

  # Gate 3: skipping is a decision a person makes and explains; an approved doc is changed, not skipped.
  if [ "$status" = skipped ]; then
    [ -n "$by" ] || die "skipping $stage needs --by <name> (a person decides to skip a stage)"
    [ -n "$reason" ] || die "skipping $stage needs --reason \"<why>\""
    [ "$current" != approved ] || gate "$stage is approved; change it with /feature-change instead of skipping it."
  fi

  fm_stage_set "$f" "$stage" status "$status"
  fm_stage_set "$f" "$stage" date "\"$TODAY\""
  [ -n "$owner" ] && [ "$stage" != execution ] && fm_stage_set "$f" "$stage" owner "\"$owner\""

  case "$status" in
    approved)
      fm_stage_set "$f" "$stage" approved_by "\"$by\""
      fm_stage_set "$f" "$stage" self_approved "$self"
      fm_top_set "$f" current_stage "$(next_stage "$stage")"
      note=""; [ "$self" = true ] && note=" (self-approved)"
      append_log "$f" "$stage approved by $by$note"
      ;;
    not_needed)
      fm_stage_set "$f" "$stage" approved_by "\"$by\""
      fm_stage_set "$f" "$stage" self_approved "$self"
      fm_top_set "$f" current_stage "$(next_stage "$stage")"
      append_log "$f" "ux not needed (no UI), decided by $by. Reason: $reason"
      ;;
    skipped)
      fm_stage_set "$f" "$stage" approved_by "\"$by\""
      fm_stage_set "$f" "$stage" self_approved "$self"
      fm_top_set "$f" current_stage "$(next_stage "$stage")"
      note=""; [ "$self" = true ] && note=" (self-approved)"
      append_log "$f" "$stage skipped by $by$note. Reason: $reason"
      ;;
    done)  # execution complete
      fm_top_set "$f" current_stage review
      append_log "$f" "execution done; all planned tasks complete"
      ;;
    changes_requested)
      if [ "$stage" = loadtest ]; then
        fm_stage_set "$f" execution status in_progress
        fm_stage_set "$f" execution date "\"$TODAY\""
        fm_top_set "$f" current_stage execution
        append_log "$f" "load test found issues${by:+ (by $by)}; feature back to execution"
      elif [ "$stage" = review ]; then
        fm_stage_set "$f" execution status in_progress
        fm_stage_set "$f" execution date "\"$TODAY\""
        fm_top_set "$f" current_stage execution
        append_log "$f" "review NO-GO${by:+ (by $by)}; feature back to execution"
      else
        fm_top_set "$f" current_stage "$stage"
        append_log "$f" "$stage changes requested${by:+ by $by}"
      fi
      ;;
    draft|in_review|in_progress)
      fm_top_set "$f" current_stage "$stage"
      ;;
  esac
  printf '%s %s -> %s\n' "$slug" "$stage" "$status"
}

cmd_task() {
  [ $# -ge 3 ] || die "usage: tracker.sh task <slug> <task-id> <status> [--title <text>] [--owner <name>] [--commit <sha>] [--reason <text>] [--override \"<reason>\"]"
  slug=$1; id=$2; status=$3; shift 3
  title=""; owner=""; commit=""; reason=""; reason_set=0; override=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --title)    [ $# -ge 2 ] || die "--title needs a value"; title=$(clean_text "$2"); shift 2 ;;
      --owner)    [ $# -ge 2 ] || die "--owner needs a value"; owner=$(clean_text "$2"); shift 2 ;;
      --commit)   [ $# -ge 2 ] || die "--commit needs a value"; commit=$(clean_text "$2"); shift 2 ;;
      --reason)   [ $# -ge 2 ] || die "--reason needs a value"; reason=$(clean_text "$2"); reason_set=1; shift 2 ;;
      --override) [ $# -ge 2 ] || die "--override needs a reason"; override=$(clean_text "$2"); shift 2 ;;
      *) die "unknown option '$1'" ;;
    esac
  done
  printf '%s\n' "$id" | grep -Eq '^[A-Z]+[0-9]+$' || die "invalid task id '$id' (e.g. T1, T12, F1)"
  in_list "$status" "todo in_progress done blocked" || die "invalid task status '$status' (todo in_progress done blocked)"
  [ "$status" = blocked ] && [ -z "$reason" ] && die "blocked needs --reason <text>"
  [ -n "$commit" ] && { printf '%s\n' "$commit" | grep -Eq '^[0-9a-f]{7,40}$' || die "invalid commit sha '$commit'"; }
  f=$(resolve_write "$slug")

  if [ "$status" != todo ]; then
    plan=$(fm_stage_get "$f" plan status)
    if [ "$plan" != approved ]; then
      if [ -n "$override" ]; then
        append_log "$f" "OVERRIDE task $id=$status while plan=$plan. Reason: $override"
      else
        gate "task $id cannot move to '$status': plan is '$plan', needs 'approved'. Re-run with --override \"<reason>\"."
      fi
    fi
  fi
  # Done clears a stale blocked reason unless a new one is given.
  if [ "$status" = done ] && [ "$reason_set" = 0 ]; then reason=""; reason_set=1; fi

  task_upsert "$f" "$id" "$status" "$title" "$owner" "$commit" "$reason" "$reason_set"
  recount_tasks "$f"
  if [ "$status" = in_progress ] || [ "$status" = done ]; then
    ex=$(fm_stage_get "$f" execution status)
    if [ "$ex" = not_started ] || [ "$ex" = stale ]; then
      fm_stage_set "$f" execution status in_progress
      fm_stage_set "$f" execution date "\"$TODAY\""
      fm_top_set "$f" current_stage execution
    fi
  fi
  if [ "$status" = in_progress ] || [ "$status" = done ]; then
    if [ "$(stage_status "$f" loadtest)" = approved ]; then
      fm_stage_set "$f" loadtest status stale
      fm_stage_set "$f" loadtest date "\"$TODAY\""
      append_log "$f" "loadtest marked stale: task $id changed code after the load test was signed off"
    fi
  fi
  [ "$status" = blocked ] && append_log "$f" "task $id blocked: $reason"
  printf '%s %s -> %s (%s/%s done)\n' "$slug" "$id" "$status" \
    "$(fm_stage_get "$f" execution tasks_done)" "$(fm_stage_get "$f" execution tasks_total)"
}

cmd_tasks() {
  [ $# -ge 1 ] || die "usage: tracker.sh tasks <slug|-> [--status <status>]"
  f=$(resolve_read "$1"); shift
  want=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --status) [ $# -ge 2 ] || die "--status needs a value"; want=$2; shift 2 ;;
      *) die "unknown option '$1'" ;;
    esac
  done
  if [ -n "$want" ]; then tasks_tsv "$f" | awk -F '\t' -v w="$want" '$4 == w'
  else tasks_tsv "$f"; fi
}

cmd_log() {
  [ $# -ge 2 ] || die "usage: tracker.sh log <slug> \"<message>\""
  f=$(resolve_write "$1")
  append_log "$f" "$2"
  printf 'logged\n'
}

cmd_stale() {
  [ $# -ge 3 ] && [ "$2" = "--from" ] || die "usage: tracker.sh stale <slug> --from <stage>"
  slug=$1; from=$3
  fi_=$(stage_index "$from"); [ "$fi_" -gt 0 ] || die "unknown stage '$from'"
  f=$(resolve_write "$slug")
  marked=""
  for s in $ALL_STAGES; do
    [ "$(stage_index "$s")" -gt "$fi_" ] || continue
    st=$(stage_status "$f" "$s")
    if [ "$st" != not_started ] && [ "$st" != stale ] && [ "$st" != skipped ] && [ "$st" != not_needed ]; then
      fm_stage_set "$f" "$s" status stale
      fm_stage_set "$f" "$s" date "\"$TODAY\""
      marked="$marked $s"
    fi
  done
  if [ -n "$marked" ]; then
    append_log "$f" "marked stale after $from change:$marked"
    printf 'stale:%s\n' "$marked"
  else
    printf 'stale: none\n'
  fi
}

cmd_close() {
  [ $# -ge 1 ] || die "usage: tracker.sh close <slug> --by <name> [--override \"<reason>\"]"
  slug=$1; shift; by=""; override=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --by)       [ $# -ge 2 ] || die "--by needs a value"; by=$(clean_text "$2"); shift 2 ;;
      --override) [ $# -ge 2 ] || die "--override needs a reason"; override=$(clean_text "$2"); shift 2 ;;
      *) die "unknown option '$1'" ;;
    esac
  done
  [ -n "$by" ] || die "close needs --by <name>"
  f=$(resolve_write "$slug")
  rv=$(fm_stage_get "$f" review status)
  if [ "$rv" != approved ]; then
    if [ -n "$override" ]; then append_log "$f" "OVERRIDE close while review=$rv. Reason: $override"
    else gate "cannot close: review is '$rv', needs 'approved'. Re-run with --override \"<reason>\"."; fi
  fi
  fm_top_set "$f" current_stage done
  append_log "$f" "feature closed by $by"
  printf '%s -> done\n' "$slug"
}

cmd_validate() {
  [ $# -ge 1 ] || die "usage: tracker.sh validate <slug|->"
  arg=$1
  f=$(resolve_read "$arg")
  errs=""
  add() { errs="$errs
  - $*"; }

  first=$(head -n 1 "$f" | tr -d '\r')
  [ "$first" = "---" ] || add "front matter must start with '---' on line 1"
  closes=$(awk '{ sub(/\r$/, "") } $0 == "---" { c++ } END { print c + 0 }' "$f")
  [ "$closes" -ge 2 ] || add "front matter is not closed with '---'"

  feature=$(fm_top_get "$f" feature)
  branch=$(fm_top_get "$f" branch)
  cur=$(fm_top_get "$f" current_stage)
  [ -n "$feature" ] || add "missing 'feature'"
  if [ "$arg" != "-" ] && [ -n "$feature" ] && [ "$feature" != "$arg" ]; then add "feature '$feature' does not match slug '$arg'"; fi
  [ -n "$feature" ] && [ "$branch" != "feature/$feature" ] && add "branch '$branch' should be 'feature/$feature'"
  in_list "$cur" "$ALL_STAGES done" || add "invalid current_stage '$cur'"

  for s in $STAGES; do
    st=$(stage_status "$f" "$s")
    if [ -z "$st" ]; then add "stage '$s' missing or has no status"; continue; fi
    in_list "$st" "$(valid_statuses "$s")" || add "stage '$s' has invalid status '$st'"
    if [ "$st" = approved ] && [ -z "$(fm_stage_get "$f" "$s" approved_by)" ]; then add "stage '$s' approved without approved_by"; fi
    if [ "$st" = skipped ] && [ -z "$(fm_stage_get "$f" "$s" approved_by)" ]; then add "stage '$s' skipped without a name (approved_by)"; fi
    if [ "$st" = skipped ] && ! grep -q "$s skipped by .*Reason: " "$f"; then add "stage '$s' skipped without a logged reason"; fi
    if [ "$st" = not_needed ] && grep -q '^  ux: *[{]' "$f"; then
      [ -n "$(fm_stage_get "$f" "$s" approved_by)" ] || add "stage 'ux' is not_needed without a name (approved_by)"
      grep -q "ux not needed (no UI), decided by .*Reason: " "$f" || add "stage 'ux' is not_needed without a logged reason"
    fi
  done

  # Optional load test: valid status, named decisions, and only after execution.
  lt=$(stage_status "$f" loadtest)
  if ! in_list "$lt" "$(valid_statuses loadtest)"; then add "stage 'loadtest' has invalid status '$lt'"
  else
    if in_list "$lt" "approved skipped" && [ -z "$(fm_stage_get "$f" loadtest approved_by)" ]; then add "stage 'loadtest' is $lt without a name (approved_by)"; fi
    if [ "$lt" = skipped ] && ! grep -q "loadtest skipped by .*Reason: " "$f"; then add "stage 'loadtest' skipped without a logged reason"; fi
    if [ "$lt" = in_progress ] && [ "$(fm_stage_get "$f" execution status)" != done ] && ! grep -q "OVERRIDE set loadtest=" "$f"; then
      add "stage 'loadtest' is in_progress but execution is not done (no override logged)"
    fi
  fi

  # Ordering: an active stage needs every earlier stage complete, unless an override was logged.
  for s in $STAGES; do
    st=$(stage_status "$f" "$s")
    in_list "$st" "not_started stale changes_requested not_needed" && continue
    [ "$s" = review ] && [ "$st" = changes_requested ] && continue
    grep -q "OVERRIDE set $s=" "$f" && continue
    si=$(stage_index "$s")
    for e in $STAGES; do
      [ "$(stage_index "$e")" -lt "$si" ] || continue
      es=$(stage_status "$f" "$e")
      need=approved; [ "$e" = execution ] && need=done
      prev_ok "$es" "$need" || add "stage '$s' is '$st' but earlier stage '$e' is '$es' (needs '$need'; no override logged)"
    done
  done

  # Tasks table vs counts.
  tsv=$(tasks_tsv "$f")
  total=$(printf '%s' "$tsv" | awk 'NF { c++ } END { print c + 0 }')
  dn=$(printf '%s' "$tsv" | awk -F '\t' '$4 == "done" { c++ } END { print c + 0 }')
  [ "$(fm_stage_get "$f" execution tasks_total)" = "$total" ] || add "execution.tasks_total does not match the Tasks table ($total rows)"
  [ "$(fm_stage_get "$f" execution tasks_done)" = "$dn" ] || add "execution.tasks_done does not match the Tasks table ($dn done)"
  bad=$(printf '%s\n' "$tsv" | awk -F '\t' 'NF && $4 !~ /^(todo|in_progress|done|blocked)$/ { printf "%s(%s) ", $1, $4 }')
  [ -z "$bad" ] || add "tasks with invalid status: $bad"
  nob=$(printf '%s\n' "$tsv" | awk -F '\t' 'NF && $4 == "blocked" && $6 == "" { printf "%s ", $1 }')
  [ -z "$nob" ] || add "blocked tasks without a reason: $nob"
  dup=$(printf '%s\n' "$tsv" | awk -F '\t' 'NF { if (seen[$1]++) printf "%s ", $1 }')
  [ -z "$dup" ] || add "duplicate task ids: $dup"

  if [ -n "$errs" ]; then
    printf 'INVALID %s:%s\n' "$f" "$errs" >&2
    exit 3
  fi
  printf 'OK %s\n' "${feature:-tracker}"
}

cmd_red_check() {
  [ $# -ge 1 ] || die "usage: tracker.sh red-check <slug|->"
  f=$(resolve_read "$1")
  rows=$(tasks_tsv "$f" | awk -F '	' '$4 == "done" { print $1 }' | while IFS= read -r id; do
    [ -n "$id" ] || continue
    line=$(grep -E "^- [0-9-]+ $id red: " "$f" | tail -n 1)
    if [ -z "$line" ]; then printf '%s	missing
' "$id"
    elif printf '%s
' "$line" | grep -qi "red: not observed"; then printf '%s	not-observed	%s
' "$id" "${line#*red: }"
    else printf '%s	logged	%s
' "$id" "${line#*red: }"; fi
  done)
  if [ -z "$rows" ]; then
    printf 'result=NOT-EVALUATED
reason=no done tasks
'; return 2
  fi
  if printf '%s
' "$rows" | grep -q '	missing$'; then res=FAIL; rc=1
  elif printf '%s
' "$rows" | grep -q '	not-observed	'; then res=NOT-EVALUATED; rc=2
  else res=PASS; rc=0; fi
  printf 'result=%s
---
%s
' "$res" "$rows"
  return $rc
}

cmd_path() {
  [ $# -ge 1 ] || die "usage: tracker.sh path <slug>"
  valid_slug "$1"; tracker_file "$1"
}

[ $# -ge 1 ] || { sed -n '2,41p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }
cmd=$1; shift
case "$cmd" in
  init) cmd_init "$@" ;;
  get) cmd_get "$@" ;;
  set) cmd_set "$@" ;;
  task) cmd_task "$@" ;;
  tasks) cmd_tasks "$@" ;;
  log) cmd_log "$@" ;;
  stale) cmd_stale "$@" ;;
  close) cmd_close "$@" ;;
  validate) cmd_validate "$@" ;;
  red-check) cmd_red_check "$@" ;;
  path) cmd_path "$@" ;;
  -h|--help|help) sed -n '2,41p' "$0" | sed 's/^# \{0,1\}//' ;;
  *) die "unknown command '$cmd' (init get set task tasks log stale close validate red-check path)" ;;
esac
