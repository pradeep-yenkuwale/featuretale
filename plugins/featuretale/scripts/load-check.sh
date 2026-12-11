#!/usr/bin/env sh
# featuretale load-check.sh: run a load test safely and describe how the system behaved.
#
# A load test is not a unit test. The main output is the system's behaviour as load
# rises and falls: latency, throughput and errors per time window, where latency starts
# to climb (knee), where throughput stops growing (saturation), whether it recovers when
# load drops, and drift over a long run. Targets, when given, are checked second.
#
# Usage:
#   load-check.sh host <url>
#       Is this target allowed? Allowed: loadtest_hosts in architectures/_project.md
#       (space-separated; ".example.com" matches subdomains). Default: localhost 127.0.0.1
#       ::1 0.0.0.0 host.docker.internal. Exit 0 allowed, 3 refused, 64 usage.
#   load-check.sh run <scenario> --target <url> --shape <smoke|step|spike|soak> --out <dir>
#                     [--allow-host]
#       Runs cmd_loadtest. Placeholders: <scenario> <target> <shape> <results> <max_users>;
#       the same values are exported as FT_SCENARIO FT_TARGET FT_SHAPE FT_RESULTS FT_MAX_USERS
#       (loadtest_max_users, default 50). If cmd_load_monitor is set, it runs every
#       loadtest_monitor_every seconds (default 5) during the test, into <dir>/monitor.log.
#       Writes <dir>/run.log (tool output) and <dir>/run.env (times, exit code, host).
#       --allow-host: the user explicitly confirmed a host that is not in loadtest_hosts.
#       Prints status=RAN|NOT-RUN|REFUSED. Exit 0 ran (the tool's own exit code is in
#       run.env; behaviour comes from analyze), 2 not run, 3 refused, 64 usage.
#   load-check.sh analyze <results> [--format auto|generic|k6|jmeter|vegeta] [--window <s>]
#                         [--p95 <ms>] [--p99 <ms>] [--errors <pct>] [--rps <n>]
#       Behaviour report from per-request results (see Output). With --rps, the result is
#       whether the highest load that met every latency/error target reached that rate;
#       without it, the whole run is checked against the targets. No targets: NOT-EVALUATED.
#       Exit 0 PASS, 1 FAIL, 2 NOT-EVALUATED, 64 usage or unreadable results.
#
# Result formats (one row per request):
#   generic  header row with: timestamp,latency_ms,ok  and optional label,status,users
#            (timestamp in seconds or milliseconds; ok = 1/0 or true/false)
#   k6       k6 run --out csv=<results>
#   jmeter   jmeter -n ... -l <results>   (CSV JTL with a header row)
#   vegeta   vegeta attack ... | vegeta encode --to csv > <results>
#
# Output of analyze: key=value lines, then "--- timeline", "--- endpoints", "--- errors"
# tab-separated sections.

set -eu

die() { printf 'load-check.sh: %s\n' "$*" >&2; exit 64; }

if git rev-parse --git-dir >/dev/null 2>&1; then ROOT=$(git rev-parse --show-toplevel); else ROOT=$(pwd); fi
PROFILE="$ROOT/architectures/_project.md"
TAB=$(printf '\t')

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

is_num() { printf '%s\n' "$1" | grep -Eq '^[0-9]+(\.[0-9]+)?$'; }

# ---------- host ----------

url_host() {
  printf '%s\n' "$1" | awk '{
    u = $0; sub(/^[A-Za-z][A-Za-z0-9+.-]*:\/\//, "", u)
    sub(/[\/?#].*$/, "", u); sub(/^.*@/, "", u)
    if (u ~ /^\[/) { sub(/^\[/, "", u); sub(/\].*$/, "", u) } else sub(/:[0-9]*$/, "", u)
    print tolower(u) }'
}

host_allowed() { # host_allowed <host>
  allowed=$(profile_get loadtest_hosts)
  [ -n "$allowed" ] || allowed="localhost 127.0.0.1 ::1 0.0.0.0 host.docker.internal"
  for a in $(printf '%s' "$allowed" | tr 'A-Z,' 'a-z '); do
    case "$a" in
      .*) case "$1" in *"$a") return 0 ;; esac ;;
      *)  [ "$1" = "$a" ] && return 0 ;;
    esac
  done
  return 1
}

cmd_host() {
  [ $# -eq 1 ] || die "usage: load-check.sh host <url>"
  h=$(url_host "$1")
  [ -n "$h" ] || die "no host in '$1'"
  if host_allowed "$h"; then printf 'host=%s\nallowed=yes\n' "$h"; exit 0; fi
  printf 'host=%s\nallowed=no\nreason=not in loadtest_hosts; confirm with the user that it is not production and they own it\n' "$h"
  exit 3
}

# ---------- run ----------

shq() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }

cmd_run() {
  [ $# -ge 1 ] || die "usage: load-check.sh run <scenario> --target <url> --shape <shape> --out <dir> [--allow-host]"
  scenario=$1; shift
  target=""; shape=""; out=""; allow=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --target) [ $# -ge 2 ] || die "--target needs a url"; target=$2; shift 2 ;;
      --shape)  [ $# -ge 2 ] || die "--shape needs a value"; shape=$2; shift 2 ;;
      --out)    [ $# -ge 2 ] || die "--out needs a directory"; out=$2; shift 2 ;;
      --allow-host) allow=1; shift ;;
      *) die "unknown option '$1'" ;;
    esac
  done
  [ -n "$target" ] && [ -n "$shape" ] && [ -n "$out" ] || die "run needs --target, --shape and --out"
  case "$shape" in smoke|step|spike|soak) ;; *) die "unknown shape '$shape' (smoke, step, spike, soak)" ;; esac
  [ -f "$scenario" ] || [ -f "$ROOT/$scenario" ] || die "scenario not found: $scenario"

  h=$(url_host "$target"); [ -n "$h" ] || die "no host in '$target'"
  host_note="allowed"
  if ! host_allowed "$h"; then
    if [ "$allow" = 1 ]; then host_note="confirmed by user (--allow-host)"
    else
      printf 'status=REFUSED\nhost=%s\nreason=%s is not in loadtest_hosts; never load-test production or a third party. Confirm with the user, then add it to loadtest_hosts or pass --allow-host.\n' "$h" "$h"
      exit 3
    fi
  fi

  cmd=$(profile_get cmd_loadtest)
  [ -n "$cmd" ] || { printf 'status=NOT-RUN\nreason=no cmd_loadtest in architectures/_project.md\n'; exit 2; }
  max=$(profile_get loadtest_max_users); is_num "${max:-x}" || max=50
  every=$(profile_get loadtest_monitor_every); is_num "${every:-x}" || every=5
  mon=$(profile_get cmd_load_monitor)

  mkdir -p "$out"
  out=$(CDPATH='' cd -- "$out" && pwd)
  results="$out/results.csv"
  rm -f "$results" "$out/monitor.log"
  run=$(printf '%s' "$cmd" | awk -v s="$(shq "$scenario")" -v t="$(shq "$target")" -v sh="$shape" \
    -v r="$(shq "$results")" -v m="$max" \
    '{ gsub(/<scenario>/, s); gsub(/<target>/, t); gsub(/<shape>/, sh); gsub(/<results>/, r); gsub(/<max_users>/, m); print }')

  mon_pid=""
  if [ -n "$mon" ]; then
    ( cd "$ROOT" && while :; do printf '# t=%s\n' "$(date +%s)"; sh -c "$mon" 2>&1 || true; sleep "$every"; done ) > "$out/monitor.log" 2>&1 &
    mon_pid=$!
  fi
  stop_monitor() { [ -n "$mon_pid" ] && { kill "$mon_pid" 2>/dev/null || true; wait "$mon_pid" 2>/dev/null || true; }; mon_pid=""; }
  trap stop_monitor EXIT INT TERM

  start=$(date +%s)
  set +e
  ( cd "$ROOT" && FT_SCENARIO=$scenario FT_TARGET=$target FT_SHAPE=$shape FT_RESULTS=$results FT_MAX_USERS=$max \
      sh -c "$run" ) > "$out/run.log" 2>&1
  rc=$?
  set -e
  end=$(date +%s)
  stop_monitor

  printf 'start=%s\nend=%s\nexit_code=%s\nshape=%s\ntarget=%s\nhost=%s (%s)\nmax_users=%s\ncommand=%s\n' \
    "$start" "$end" "$rc" "$shape" "$target" "$h" "$host_note" "$max" "$run" > "$out/run.env"

  if [ "$rc" = 126 ] || [ "$rc" = 127 ]; then
    printf 'status=NOT-RUN\nreason=cmd_loadtest could not start (exit %s): %s\nlog=%s/run.log\n' "$rc" "$run" "$out"; exit 2
  fi
  if [ ! -s "$results" ]; then
    printf 'status=NOT-RUN\nreason=the tool exited %s but wrote no results to %s (does cmd_loadtest use <results>?)\nlog=%s/run.log\n' "$rc" "$results" "$out"; exit 2
  fi
  printf 'status=RAN\nexit_code=%s\nduration_s=%s\nresults=%s\nlog=%s/run.log\n' "$rc" "$((end - start))" "$results" "$out"
  [ -n "$mon" ] && printf 'monitor=%s/monitor.log\n' "$out"
  printf 'note=exit_code is the tool'"'"'s own (non-zero can mean its thresholds failed); run analyze for the behaviour\n---\n'
  tail -n 20 "$out/run.log"
  exit 0
}

# ---------- analyze ----------

detect_format() { # detect_format <file>
  head -n 1 "$1" | tr -d '\r' | awk -F ',' '
    /^metric_name,/                        { print "k6"; exit }
    /timeStamp/ && /elapsed/               { print "jmeter"; exit }
    /(^|,)latency_ms(,|$)/                 { print "generic"; exit }
    $1 ~ /^[0-9]{15,}$/ && $2 ~ /^[0-9]+$/ { print "vegeta"; exit }
    { print "unknown" }'
}

# Normalise to:  R <t_s> <latency_ms> <ok 1/0> <label> <status>   and   U <t_s> <users>
normalize() { # normalize <file> <format>
  awk -v fmt="$2" '
    function csv(s, a,   n, i, c, f, q) {
      if (index(s, "\"") == 0) return split(s, a, ",")
      n = 0; f = ""; q = 0
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (q) { if (c == "\"") { if (substr(s, i + 1, 1) == "\"") { f = f c; i++ } else q = 0 } else f = f c }
        else if (c == "\"") q = 1
        else if (c == ",") { a[++n] = f; f = "" }
        else f = f c
      }
      a[++n] = f; return n
    }
    function col(name) { return (name in h) ? v[h[name]] : "" }
    function clean(s) { gsub(/\t/, " ", s); return (s == "") ? "-" : s }
    function okv(s) { s = tolower(s); return (s == "1" || s == "true" || s == "ok" || s == "yes") ? 1 : 0 }
    function emit(t, lat, ok, label, status) {
      if (t == "" || lat == "") return
      printf "R\t%.3f\t%s\t%d\t%s\t%s\n", t, lat + 0, ok, clean(label), clean(status)
    }
    { sub(/\r$/, "") }
    $0 == "" { next }
    fmt != "vegeta" && NR == 1 { n = csv($0, hd); for (i = 1; i <= n; i++) h[hd[i]] = i; next }
    {
      csv($0, v)
      if (fmt == "generic") {
        t = col("timestamp") + 0; if (t > 100000000000) t = t / 1000
        emit(t, col("latency_ms"), okv(col("ok")), col("label"), col("status"))
        if (col("users") != "") printf "U\t%.3f\t%s\n", t, col("users") + 0
      } else if (fmt == "k6") {
        m = col("metric_name"); t = col("timestamp") + 0; if (t > 100000000000) t = t / 1000
        if (m == "http_req_duration") {
          st = col("status"); er = col("expected_response")
          ok = (er != "") ? (er == "true") : (st + 0 > 0 && st + 0 < 400)
          lb = col("name"); if (lb == "") lb = col("url")
          if (col("method") != "") lb = col("method") " " lb
          emit(t, col("metric_value"), ok, lb, st)
        } else if (m == "vus") printf "U\t%.3f\t%s\n", t, col("metric_value") + 0
      } else if (fmt == "jmeter") {
        t = col("timeStamp") / 1000
        emit(t, col("elapsed"), okv(col("success")), col("label"), col("responseCode"))
        if (col("allThreads") != "") printf "U\t%.3f\t%s\n", t, col("allThreads") + 0
      } else if (fmt == "vegeta") {
        st = v[2] + 0
        emit(v[1] / 1000000000, v[3] / 1000000, (st >= 200 && st < 400 && v[6] == ""), v[10] " " v[11], v[2])
      }
    }' "$1"
}

cmd_analyze() {
  [ $# -ge 1 ] || die "usage: load-check.sh analyze <results> [--format f] [--window s] [--p95 ms] [--p99 ms] [--errors pct] [--rps n]"
  file=$1; shift
  fmt=auto; win=""; t95=""; t99=""; terr=""; trps=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --format) [ $# -ge 2 ] || die "--format needs a value"; fmt=$2; shift 2 ;;
      --window) [ $# -ge 2 ] || die "--window needs seconds"; win=$2; shift 2 ;;
      --p95)    [ $# -ge 2 ] || die "--p95 needs ms"; t95=$2; shift 2 ;;
      --p99)    [ $# -ge 2 ] || die "--p99 needs ms"; t99=$2; shift 2 ;;
      --errors) [ $# -ge 2 ] || die "--errors needs a percentage"; terr=$2; shift 2 ;;
      --rps)    [ $# -ge 2 ] || die "--rps needs a number"; trps=$2; shift 2 ;;
      *) die "unknown option '$1'" ;;
    esac
  done
  for x in "$win" "$t95" "$t99" "$terr" "$trps"; do [ -z "$x" ] || is_num "$x" || die "not a number: '$x'"; done
  [ -f "$file" ] && [ -s "$file" ] || die "no results file: $file"
  [ "$fmt" = auto ] && fmt=$(detect_format "$file")
  case "$fmt" in generic|k6|jmeter|vegeta) ;; *) die "unknown results format in $file (use --format generic|k6|jmeter|vegeta)" ;; esac

  tmp=$(mktemp -d 2>/dev/null || { d="${TMPDIR:-/tmp}/ft-load.$$"; mkdir -p "$d"; printf '%s' "$d"; })
  trap 'rm -rf "$tmp"' EXIT INT TERM

  normalize "$file" "$fmt" > "$tmp/norm"
  nreq=$(awk -F '\t' '$1 == "R" { c++ } END { print c + 0 }' "$tmp/norm")
  if [ "$nreq" = 0 ]; then
    printf 'result=NOT-EVALUATED\nreason=no request rows in %s (format %s)\n' "$file" "$fmt"; exit 2
  fi
  set -- $(awk -F '\t' 'NR == 1 || $2 < a { a = $2 } NR == 1 || $2 > b { b = $2 } END { printf "%.3f %.3f\n", a, b }' "$tmp/norm")
  t0=$1; t1=$2
  dur=$(awk -v a="$t0" -v b="$t1" 'BEGIN { d = b - a; if (d < 1) d = 1; printf "%.0f", d }')
  if [ -z "$win" ]; then win=$(awk -v d="$dur" 'BEGIN { w = int(d / 30); if (w < 5) w = 5; if (w > 60) w = 60; print w }'); fi

  # Per-window request rows and peak users.
  awk -F '\t' -v t0="$t0" -v W="$win" -v R="$tmp/reqs" -v U="$tmp/users" '
    { w = int(($2 - t0) / W) }
    $1 == "R" { printf "%d\t%s\t%s\t%s\t%s\n", w, $3, $4, $5, $6 > R }
    $1 == "U" { if (!(w in u) || $3 > u[w]) u[w] = $3 }
    END { for (w in u) printf "%d\t%s\n", w, u[w] > U; close(R) }' "$tmp/norm"
  [ -f "$tmp/users" ] || : > "$tmp/users"

  pct_fns='function pct(p,   i) { i = int(p * n); if (i < p * n) i++; if (i < 1) i = 1; return a[i] }'

  sort -t "$TAB" -k1,1n -k2,2g "$tmp/reqs" | awk -F '\t' "$pct_fns"'
    function flush() { if (n) printf "%d\t%d\t%d\t%.1f\t%.1f\t%.1f\n", cw, n, e, pct(0.5), pct(0.95), pct(0.99); n = 0; e = 0 }
    $1 != cw && NR > 1 { flush() }
    { cw = $1; a[++n] = $2; if ($3 == 0) e++ }
    END { flush() }' > "$tmp/win"

  set -- $(sort -t "$TAB" -k2,2g "$tmp/reqs" | awk -F '\t' "$pct_fns"'
    { a[++n] = $2; if ($3 == 0) e++ }
    END { printf "%.1f %.1f %.1f %.2f\n", pct(0.5), pct(0.95), pct(0.99), 100 * e / n }')
  o50=$1; o95=$2; o99=$3; oerr=$4

  sort -t "$TAB" -k4,4 -k2,2g "$tmp/reqs" | awk -F '\t' "$pct_fns"'
    function flush() { if (n) printf "%s\t%d\t%.1f\t%.2f\n", cl, n, pct(0.95), 100 * e / n; n = 0; e = 0 }
    $4 != cl && NR > 1 { flush() }
    { cl = $4; a[++n] = $2; if ($3 == 0) e++ }
    END { flush() }' | sort -t "$TAB" -k3,3gr | head -n 10 > "$tmp/labels"

  awk -F '\t' '$3 == 0 { c[$5 "\t" $4]++ } END { for (k in c) printf "%d\t%s\n", c[k], k }' "$tmp/reqs" \
    | sort -t "$TAB" -k1,1nr | head -n 5 > "$tmp/errors"

  awk -F '\t' -v W="$win" -v dur="$dur" -v t95="$t95" -v t99="$t99" -v terr="$terr" -v trps="$trps" \
      -v nreq="$nreq" -v o50="$o50" -v o95="$o95" -v o99="$o99" -v oerr="$oerr" -v TL="$tmp/timeline" '
    FILENAME == ARGV[1] { users[$1] = $2; hasu = 1; next }
    {
      w = $1; nw++; idx[nw] = w; n[w] = $2; e[w] = $3; p50[w] = $4; p95[w] = $5; p99[w] = $6
      len = W; rest = dur - w * W; if (rest < W && rest >= 1) len = rest
      rps[w] = $2 / len; err[w] = 100 * $3 / $2
    }
    function u(w) { return (w in users) ? users[w] : "-" }
    function at(w) { return sprintf("t=%ds, users=%s", w * W, u(w)) }
    function meets(w) {
      if (t95 != "" && p95[w] > t95 + 0) return 0
      if (t99 != "" && p99[w] > t99 + 0) return 0
      if (terr != "" && err[w] > terr + 0) return 0
      return 1
    }
    END {
      # Baseline: the best p95 of the first three windows with enough requests.
      base = ""; seen = 0
      for (i = 1; i <= nw && seen < 3; i++) { w = idx[i]; if (n[w] < 5) continue; seen++; if (base == "" || p95[w] < base) base = p95[w] }
      if (base == "") base = p95[idx[1]]
      elim = (terr != "") ? terr + 0 : 1

      knee = "none: p95 stayed within 2x baseline and errors within " elim "% for the whole run"
      for (i = 1; i <= nw; i++) { w = idx[i]
        if (base > 0 && p95[w] > 2 * base) { knee = sprintf("p95 rose to %.1f ms (%.1fx baseline) at %s, %.1f rps", p95[w], p95[w] / base, at(w), rps[w]); break }
        if (err[w] > elim) { knee = sprintf("errors reached %.2f%% at %s, %.1f rps", err[w], at(w), rps[w]); break }
      }

      pk = idx[1]; for (i = 1; i <= nw; i++) if (rps[idx[i]] > rps[pk]) pk = idx[i]
      peak = sprintf("%.1f rps at %s (p95 %.1f ms, errors %.2f%%)", rps[pk], at(pk), p95[pk], err[pk])

      if (!hasu) sat = "not measured: the results carry no concurrent-user counts"
      else {
        sat = "none seen: throughput kept growing with users"
        for (i = 1; i <= nw; i++) { w = idx[i]
          if (w > pk && (w in users) && (pk in users) && users[w] >= 1.2 * users[pk] && rps[w] <= 1.05 * rps[pk]) {
            sat = sprintf("throughput stopped growing at ~%.1f rps (%s users); at %s users it was %.1f rps with p95 %.1f ms and %.2f%% errors", rps[pk], users[pk], users[w], rps[w], p95[w], err[w]); break }
        }
      }

      last = idx[nw]
      if (!hasu) rec = "not measured: no user counts to see the load drop"
      else {
        mu = idx[1]; for (i = 1; i <= nw; i++) if ((idx[i] in users) && users[idx[i]] > users[mu]) mu = idx[i]
        if (!(last in users) || last <= mu || users[last] > 0.5 * users[mu]) rec = "not measured: the run did not end with a lower load"
        else if (base > 0 && p95[last] <= 1.5 * base && err[last] <= elim)
          rec = sprintf("recovered: after load dropped to %s users, p95 was %.1f ms (baseline %.1f ms), errors %.2f%%", users[last], p95[last], base, err[last])
        else rec = sprintf("NOT recovered: after load dropped to %s users, p95 was %.1f ms (baseline %.1f ms), errors %.2f%%; look for a backlog, exhausted pool or leak", users[last], p95[last], base, err[last])
      }

      if (nw < 6) drift = "not measured: fewer than 6 windows"
      else {
        k = int(nw / 3); a1 = 0; a2 = 0
        for (i = 1; i <= k; i++) { a1 += p95[idx[i]]; a2 += p95[idx[nw - k + i]] }
        a1 /= k; a2 /= k
        drift = (a1 > 0) ? sprintf("%+.0f%% (p95 %.1f ms in the first third, %.1f ms in the last third; meaningful at steady load, e.g. soak)", 100 * (a2 - a1) / a1, a1, a2) : "not measured"
      }

      tg = ""; if (t95 != "") tg = tg " p95<=" t95 "ms"; if (t99 != "") tg = tg " p99<=" t99 "ms"
      if (terr != "") tg = tg " errors<=" terr "%"; if (trps != "") tg = tg " rps>=" trps
      sub(/^ /, "", tg)

      cap = ""; capw = ""
      if (t95 != "" || t99 != "" || terr != "") {
        for (i = 1; i <= nw; i++) { w = idx[i]; if (meets(w) && (capw == "" || rps[w] > rps[capw])) capw = w }
        cap = (capw == "") ? "no window met the targets" : sprintf("%.1f rps at %s", rps[capw], at(capw))
      }

      if (tg == "") { res = "NOT-EVALUATED"; why = "no targets given: behaviour only" }
      else if (trps != "") {
        if (t95 == "" && t99 == "" && terr == "") { ok = 0; for (i = 1; i <= nw; i++) if (rps[idx[i]] >= trps + 0) ok = 1
          res = ok ? "PASS" : "FAIL"; why = ok ? "reached " trps " rps" : sprintf("peak was %.1f rps, below %s", rps[pk], trps) }
        else if (capw != "" && rps[capw] >= trps + 0) { res = "PASS"; why = "met every target up to " cap }
        else { res = "FAIL"; why = "targets were met only up to " ((capw == "") ? "no load at all" : cap) ", below " trps " rps" }
      } else {
        bad = ""
        if (t95 != "" && o95 > t95 + 0) bad = bad sprintf(" p95 %.1f ms > %s ms;", o95, t95)
        if (t99 != "" && o99 > t99 + 0) bad = bad sprintf(" p99 %.1f ms > %s ms;", o99, t99)
        if (terr != "" && oerr > terr + 0) bad = bad sprintf(" errors %.2f%% > %s%%;", oerr, terr)
        if (bad == "") { res = "PASS"; why = "whole run within " tg } else { res = "FAIL"; why = "whole run:" bad }
      }

      printf "result=%s\nreason=%s\n", res, why
      printf "requests=%d\nduration_s=%d\nwindow_s=%d\n", nreq, dur, W
      printf "p50_ms=%s\np95_ms=%s\np99_ms=%s\nerror_pct=%s\n", o50, o95, o99, oerr
      printf "baseline_p95_ms=%.1f\npeak_throughput=%s\nknee=%s\nsaturation=%s\nrecovery=%s\ndrift=%s\n", base, peak, knee, sat, rec, drift
      printf "targets=%s\ncapacity_within_targets=%s\n", (tg == "" ? "none" : tg), (cap == "" ? "n/a (no latency or error targets)" : cap)

      print "t_s\tusers\trps\tp50_ms\tp95_ms\tp99_ms\terrors_pct\tmeets_targets" > TL
      for (i = 1; i <= nw; i++) { w = idx[i]
        printf "%d\t%s\t%.1f\t%.1f\t%.1f\t%.1f\t%.2f\t%s\n", w * W, u(w), rps[w], p50[w], p95[w], p99[w], err[w], (tg == "" || trps != "" && t95 == "" && t99 == "" && terr == "") ? "-" : (meets(w) ? "yes" : "no") > TL }
      close(TL)
      exit (res == "PASS") ? 0 : (res == "FAIL") ? 1 : 2
    }' "$tmp/users" "$tmp/win" && rc=0 || rc=$?

  printf -- '--- timeline\n'; cat "$tmp/timeline"
  printf -- '--- endpoints (slowest p95 first)\nlabel\trequests\tp95_ms\terrors_pct\n'; cat "$tmp/labels"
  printf -- '--- errors (most frequent)\ncount\tstatus\tlabel\n'; cat "$tmp/errors"
  exit "$rc"
}

cmd=${1:-}
case "$cmd" in
  host) shift; cmd_host "$@" ;;
  run) shift; cmd_run "$@" ;;
  analyze) shift; cmd_analyze "$@" ;;
  -h|--help) sed -n '2,39p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  "") sed -n '2,39p' "$0" | sed 's/^# \{0,1\}//'; exit 64 ;;
  *) die "unknown command '$cmd' (host, run, analyze)" ;;
esac
