#!/usr/bin/env sh
# featuretale product.sh: product-level docs kept on this machine, outside any repository
# (a product is planned before it has repos).
#
# A product folder <home>/<product>/ holds product.md (/product-planning), product-design.md
# (/product-design), cto-review.md (/product-cto), ux-design.md and ux/ (/product-ux),
# features/F<n>-<slug>.md (one seed per feature, read by /feature-brd) and log.md (written
# by this script).
#
# Usage:
#   product.sh home [--set <dir>]     print the product home (or save a new one)
#   product.sh init <product>         create <home>/<product>/ (kebab-case slug)
#   product.sh list                   every product with its doc statuses
#   product.sh status <product>       doc statuses, seeds and the next step
#   product.sh path <product> [product|design|cto|ux|log|features]
#   product.sh set <product> <doc> <status> [--by <name>] [--self] [--reason <text>]
#       product  draft | in_review | approved. Reopening an approved product marks an
#                approved design stale.
#       design   draft | in_review | approved | stale. Needs product approved. Approved also
#                needs cto and ux done or skipped, a passing check, and --by. Reopening an
#                approved design marks done CTO and UX reviews stale.
#       cto, ux  draft | done | skipped | stale. Needs a design. skipped needs --reason.
#   product.sh check <product>        traceability: personas and goals -> use cases ->
#                                     features, slices, dependencies, evidence tags
#   product.sh seed <product> <F-id> <status> [--repo <name>] [--feature <slug>]
#       status: ready | brd | building | done | dropped (set by /feature-brd, /feature-close)
#   product.sh log <product> <message>
#
# Home: $FEATURETALE_PRODUCT_HOME, else the folder saved by "home --set"
# (~/.featuretale/product_home), else ~/featuretale-products.
# Exit codes: 0 ok / PASS, 1 FAIL (check), 2 not found, 3 refused by a gate, 64 usage.

set -eu

die() { printf 'product.sh: %s\n' "$*" >&2; exit 64; }
refuse() { printf 'REFUSED: %s\n' "$*" >&2; exit 3; }
today() { date +%Y-%m-%d; }

home_dir() {
  if [ -n "${FEATURETALE_PRODUCT_HOME:-}" ]; then printf '%s\n' "$FEATURETALE_PRODUCT_HOME"; return; fi
  cfg="$HOME/.featuretale/product_home"
  if [ -s "$cfg" ]; then head -n 1 "$cfg" | tr -d '\r'; return; fi
  printf '%s\n' "$HOME/featuretale-products"
}

valid_slug() { printf '%s' "$1" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$'; }

pdir() { # pdir <product>: the folder, which must exist
  valid_slug "$1" || die "product '$1' is not a kebab-case slug"
  d="$(home_dir)/$1"
  [ -d "$d" ] || { printf 'MISSING: product %s (no %s); run /product-planning\n' "$1" "$d" >&2; exit 2; }
  printf '%s\n' "$d"
}

doc_file() {
  case "$1" in
    product) echo product.md ;; design) echo product-design.md ;; cto) echo cto-review.md ;;
    ux) echo ux-design.md ;;
    log) echo log.md ;; features) echo features ;;
    *) die "unknown doc '$1' (product, design, cto, ux)" ;;
  esac
}

fm_get() { # fm_get <file> <key>
  [ -f "$1" ] || return 0
  awk -v k="$2" '{ sub(/\r$/, "") } NR == 1 { if ($0 != "---") exit; next } $0 == "---" { exit }
    index($0, k ":") == 1 { v = substr($0, length(k) + 2); sub(/[ \t]+#.*$/, "", v)
      sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v); if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
      print v; exit }' "$1"
}

fm_set() { # fm_set <file> <key> <value>: replace the key, or add it at the end of the front matter
  v=$3
  case "$v" in *[\ :#]*) v="\"$v\"" ;; esac
  awk -v k="$2" -v v="$v" '
    { sub(/\r$/, "") }
    NR == 1 && $0 == "---" { infm = 1; print; next }
    infm && $0 == "---" { if (!done) print k ": " v; infm = 0; print; next }
    infm && index($0, k ":") == 1 { print k ": " v; done = 1; next }
    { print }' "$1" > "$1.tmp.$$" && mv "$1.tmp.$$" "$1"
}

status_of() { # status_of <dir> <doc>: "missing" when the file doesn't exist
  f="$1/$(doc_file "$2")"
  if [ -f "$f" ]; then s=$(fm_get "$f" status); printf '%s\n' "${s:-draft}"; else echo missing; fi
}

log_line() { # log_line <dir> <message>
  [ -f "$1/log.md" ] || printf '# Product log\n\n' > "$1/log.md"
  printf -- '- %s %s\n' "$(today)" "$2" >> "$1/log.md"
}

seed_ids() { # seed_ids <dir>: F-ids that have a seed file
  [ -d "$1/features" ] || return 0
  for f in "$1"/features/F*.md; do [ -f "$f" ] && basename "$f" | sed 's/^\(F[0-9]*\).*/\1/'; done | sort -u | tr '\n' ' '
}

next_step() { # next_step <product> <dir>
  p=$(status_of "$2" product); d=$(status_of "$2" design); c=$(status_of "$2" cto); u=$(status_of "$2" ux)
  if [ "$p" = missing ] || [ "$p" != approved ]; then echo "/product-planning $1"
  elif [ "$d" = missing ] || [ "$d" = stale ]; then echo "/product-design $1"
  elif [ "$d" = approved ]; then echo "/feature-brd <seed> in the target repo (seeds: $2/features/)"
  else
    todo=""
    case "$c" in missing|draft|stale) todo="/product-cto $1" ;; esac
    case "$u" in missing|draft|stale) todo="${todo:+$todo and }/product-ux $1" ;; esac
    if [ -n "$todo" ]; then echo "$todo"; else echo "/product-design $1 (fold in the CTO and UX reviews and approve)"; fi
  fi
}

cmd=${1:-}
[ $# -gt 0 ] && shift
case "$cmd" in
  home)
    if [ "${1:-}" = --set ]; then
      [ $# -ge 2 ] || die "--set needs a folder"
      mkdir -p "$HOME/.featuretale" "$2"
      printf '%s\n' "$2" > "$HOME/.featuretale/product_home"
    fi
    home_dir ;;

  init)
    [ $# -ge 1 ] || die "init needs a product slug"
    valid_slug "$1" || die "product '$1' is not a kebab-case slug (e.g. pet-care-app)"
    d="$(home_dir)/$1"
    if [ -d "$d" ]; then echo "exists=$d"; exit 0; fi
    mkdir -p "$d/features"
    log_line "$d" "product folder created"
    echo "created=$d" ;;

  list)
    h=$(home_dir)
    [ -d "$h" ] || { echo "no products (home: $h)"; exit 0; }
    found=0
    for d in "$h"/*/; do
      [ -d "$d" ] || continue
      d=${d%/}; found=1
      printf '%s\tproduct=%s\tdesign=%s\tcto=%s\tux=%s\tseeds=%s\n' "$(basename "$d")" \
        "$(status_of "$d" product)" "$(status_of "$d" design)" "$(status_of "$d" cto)" "$(status_of "$d" ux)" \
        "$(seed_ids "$d" | wc -w | tr -d ' ')"
    done
    [ "$found" = 1 ] || echo "no products (home: $h)" ;;

  status)
    [ $# -ge 1 ] || die "status needs a product"
    d=$(pdir "$1")
    printf 'product=%s\nfolder=%s\nproduct.md=%s\nproduct-design.md=%s\ncto-review.md=%s\nux-design.md=%s\nseeds=%s\nnext=%s\n' \
      "$1" "$d" "$(status_of "$d" product)" "$(status_of "$d" design)" "$(status_of "$d" cto)" "$(status_of "$d" ux)" \
      "$(seed_ids "$d" | sed 's/ *$//')" "$(next_step "$1" "$d")"
    if [ -d "$d/features" ]; then
      for f in "$d"/features/F*.md; do
        [ -f "$f" ] || continue
        printf '  %s\t%s\t%s\n' "$(basename "$f" .md)" "$(fm_get "$f" status)" "$(fm_get "$f" repo)"
      done
    fi ;;

  path)
    [ $# -ge 1 ] || die "path needs a product"
    d=$(pdir "$1")
    if [ $# -ge 2 ]; then printf '%s/%s\n' "$d" "$(doc_file "$2")"; else printf '%s\n' "$d"; fi ;;

  set)
    [ $# -ge 3 ] || die "set needs <product> <doc> <status>"
    prod=$1; doc=$2; new=$3; shift 3
    by=""; self=0; reason=""
    while [ $# -gt 0 ]; do
      case "$1" in
        --by) [ $# -ge 2 ] || die "--by needs a name"; by=$2; shift 2 ;;
        --self) self=1; shift ;;
        --reason) [ $# -ge 2 ] || die "--reason needs text"; reason=$2; shift 2 ;;
        *) die "unknown option '$1'" ;;
      esac
    done
    d=$(pdir "$prod")
    f="$d/$(doc_file "$doc")"
    [ -f "$f" ] || { echo "MISSING: $f (write the doc first)"; exit 2; }
    old=$(status_of "$d" "$doc")
    case "$doc:$new" in
      product:draft|product:in_review|product:approved) ;;
      design:draft|design:in_review|design:approved|design:stale) ;;
      cto:draft|cto:done|cto:skipped|cto:stale) ;;
      ux:draft|ux:done|ux:skipped|ux:stale) ;;
      *) die "'$new' is not a status of $doc" ;;
    esac
    if [ "$doc" = design ] && [ "$new" != stale ] && [ "$(status_of "$d" product)" != approved ]; then
      refuse "product.md is not approved; finish /product-planning first"
    fi
    case "$new" in approved|done) [ -n "$by" ] || refuse "$doc $new needs --by <name> (a person approves, never the agent)" ;; esac
    case "$doc:$new" in cto:skipped|ux:skipped) [ -n "$reason" ] || refuse "skipping the $doc review needs --reason" ;; esac
    case "$doc" in cto|ux) [ -f "$d/product-design.md" ] || refuse "there is no product-design.md to review; run /product-design first" ;; esac
    if [ "$doc:$new" = design:approved ]; then
      c=$(status_of "$d" cto)
      case "$c" in done|skipped) ;; *) refuse "the CTO review is '$c'; run /product-cto (or skip it with a reason) before approving the design" ;; esac
      u=$(status_of "$d" ux)
      case "$u" in done|skipped) ;; *) refuse "the UX review is '$u'; run /product-ux (or skip it with a reason) before approving the design" ;; esac
      if ! sh "$0" check "$prod" >/dev/null 2>&1; then
        refuse "the traceability check fails; run: product.sh check $prod"
      fi
    fi
    fm_set "$f" status "$new"
    fm_set "$f" updated "$(today)"
    if [ "$new" = approved ] || [ "$new" = done ]; then
      fm_set "$f" approved_by "$by"
      fm_set "$f" approved "$(today)"
    fi
    msg="$doc: $old -> $new"
    [ -z "$by" ] || msg="$msg by $by"
    [ "$self" = 0 ] || msg="$msg (self-approved)"
    [ -z "$reason" ] || msg="$msg: $reason"
    log_line "$d" "$msg"
    # Downstream docs built on an approved doc go stale when it reopens.
    if [ "$old" = approved ] && [ "$new" != approved ]; then
      if [ "$doc" = product ] && [ "$(status_of "$d" design)" = approved ]; then
        fm_set "$d/product-design.md" status stale
        log_line "$d" "design: approved -> stale (product.md reopened)"
        echo "stale=design"
        for r in cto ux; do
          if [ "$(status_of "$d" "$r")" = done ]; then
            fm_set "$d/$(doc_file "$r")" status stale
            log_line "$d" "$r: done -> stale (the design it reviewed is stale)"
            echo "stale=$r"
          fi
        done
      fi
      if [ "$doc" = design ]; then
        for r in cto ux; do
          if [ "$(status_of "$d" "$r")" = done ]; then
            fm_set "$d/$(doc_file "$r")" status stale
            log_line "$d" "$r: done -> stale (product-design.md reopened)"
            echo "stale=$r"
          fi
        done
      fi
    fi
    echo "$doc=$new" ;;

  seed)
    [ $# -ge 3 ] || die "seed needs <product> <F-id> <status>"
    prod=$1; fid=$2; new=$3; shift 3
    case "$new" in ready|brd|building|done|dropped) ;; *) die "seed status '$new' is not one of ready, brd, building, done, dropped" ;; esac
    repo=""; feat=""
    while [ $# -gt 0 ]; do
      case "$1" in
        --repo) [ $# -ge 2 ] || die "--repo needs a name"; repo=$2; shift 2 ;;
        --feature) [ $# -ge 2 ] || die "--feature needs a slug"; feat=$2; shift 2 ;;
        *) die "unknown option '$1'" ;;
      esac
    done
    d=$(pdir "$prod")
    f=""; for s in "$d"/features/"$fid"-*.md; do [ -f "$s" ] && f=$s; done
    [ -n "$f" ] || { echo "MISSING: no seed $fid in $d/features"; exit 2; }
    fm_set "$f" status "$new"
    [ -z "$repo" ] || fm_set "$f" repo "$repo"
    [ -z "$feat" ] || fm_set "$f" feature "$feat"
    fm_set "$f" updated "$(today)"
    log_line "$d" "seed $fid: $new${repo:+ in $repo}${feat:+ as $feat}"
    echo "$fid=$new" ;;

  log)
    [ $# -ge 2 ] || die "log needs <product> <message>"
    d=$(pdir "$1"); log_line "$d" "$2"; echo logged ;;

  check)
    [ $# -ge 1 ] || die "check needs a product"
    d=$(pdir "$1")
    [ -f "$d/product.md" ] || { echo "result=NOT-EVALUATED"; echo "reason=no product.md"; exit 2; }
    [ -f "$d/product-design.md" ] || { echo "result=NOT-EVALUATED"; echo "reason=no product-design.md"; exit 2; }
    out=$(awk -v seeds=" $(seed_ids "$d")" -v dstatus="$(status_of "$d" design)" '
      function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
      function refs(s, re,   n, t, i, o) { gsub(/`/, "", s); n = split(s, t, /[^A-Za-z0-9]+/); o = ""
        for (i = 1; i <= n; i++) if (t[i] ~ re) o = o " " t[i]; return trim(o) }
      function col(re,   i) { for (i = 1; i <= hn; i++) if (H[i] ~ re) return c[i]; return "" }
      function rank(s) { s = tolower(s); if (s == "mvp") return 1; if (s ~ /^r[0-9]+$/) return substr(s, 2) + 0; if (s == "later") return 99; return 0 }
      function add(kind, id, msg) { printf "%s\t%s\t%s\n", kind, id, msg; bad++ }
      { sub(/\r$/, "") }
      FNR == 1 { file++; hdr = 0 }
      !/^[ \t]*\|/ { hdr = 0; next }
      { n = split($0, raw, "|"); nc = 0; for (i = 2; i < n; i++) c[++nc] = trim(raw[i]) }
      !hdr { hdr = 1; hn = nc; for (i = 1; i <= nc; i++) H[i] = tolower(c[i]); next }
      c[1] ~ /^:?-+:?$/ { next }
      {
        id = c[1]
        if (H[1] != "id" || id !~ /^(P|G|UC|F)[0-9]+$/) next
        if (id in seen) { add("duplicate", id, "the id is used twice") ; next }
        seen[id] = 1
        if (file == 1 && id ~ /^P/) { np++; P[id] = 1 }
        else if (file == 1 && id ~ /^G/) { ng++; G[id] = 1; ev = tolower(col("evidence"))
          if (ev !~ /(founder|research|assumption)/) add("evidence", id, "Evidence must say founder, research (with a link) or assumption") }
        else if (file == 2 && id ~ /^UC/) { nu++; U[id] = 1; uorder[nu] = id
          up[id] = refs(col("persona|user"), "^P[0-9]+$"); ug[id] = refs(col("goal"), "^G[0-9]+$") }
        else if (file == 2 && id ~ /^F[0-9]/) { nf++; F[id] = 1; forder[nf] = id
          fu[id] = refs(col("use case"), "^UC[0-9]+$"); fd[id] = refs(col("depend"), "^F[0-9]+$")
          fs[id] = trim(col("slice|release")); fr[id] = tolower(col("ready")) }
      }
      END {
        if (!np) add("missing", "-", "product.md has no personas (P1, P2... in the Target users table)")
        if (!ng) add("missing", "-", "product.md has no goals (G1, G2... in the Goals table)")
        if (!nu) add("missing", "-", "product-design.md has no use cases (UC1, UC2...)")
        if (!nf) add("missing", "-", "product-design.md has no features (F1, F2...)")
        for (k = 1; k <= nu; k++) { u = uorder[k]
          if (up[u] == "") add("unlinked", u, "use case names no persona")
          if (ug[u] == "") add("unlinked", u, "use case serves no goal")
          m = split(up[u], a, " "); for (i = 1; i <= m; i++) { usedP[a[i]] = 1; if (!(a[i] in P)) add("unknown", u, "persona " a[i] " is not in product.md") }
          m = split(ug[u], a, " "); for (i = 1; i <= m; i++) { usedG[a[i]] = 1; if (!(a[i] in G)) add("unknown", u, "goal " a[i] " is not in product.md") }
        }
        for (k = 1; k <= nf; k++) { f = forder[k]
          if (fu[f] == "") add("unlinked", f, "feature serves no use case")
          m = split(fu[f], a, " "); for (i = 1; i <= m; i++) { usedU[a[i]] = 1; if (!(a[i] in U)) add("unknown", f, "use case " a[i] " is not in the Use cases table") }
          r = rank(fs[f]); if (!r) add("slice", f, "Slice must be MVP, R2, R3... or Later (got \"" fs[f] "\")")
          m = split(fd[f], a, " ")
          for (i = 1; i <= m; i++) {
            if (!(a[i] in F)) { add("unknown", f, "depends on " a[i] ", which is not a feature"); continue }
            if (a[i] == f) { add("dependency", f, "depends on itself"); continue }
            if (r && rank(fs[a[i]]) > r) add("order", f, "is in " fs[f] " but depends on " a[i] " in " fs[a[i]])
          }
          if (dstatus == "approved" && fr[f] ~ /^(yes|y|ready)/ && index(seeds, " " f " ") == 0) add("seed", f, "ready feature has no seed in features/")
        }
        for (g in G) if (!(g in usedG)) add("uncovered", g, "goal has no use case")
        for (p in P) if (!(p in usedP)) add("uncovered", p, "persona has no use case (drop it or add one)")
        for (u in U) if (!(u in usedU)) add("uncovered", u, "use case has no feature")
        printf "counts\t-\tpersonas=%d goals=%d use_cases=%d features=%d\n", np, ng, nu, nf
        exit (bad > 0)
      }' "$d/product.md" "$d/product-design.md") && rc=0 || rc=$?
    counts=$(printf '%s\n' "$out" | awk -F '\t' '$1 == "counts" { print $3 }')
    finds=$(printf '%s\n' "$out" | awk -F '\t' '$1 != "counts" && NF' | sort)
    if [ "$rc" = 0 ]; then
      printf 'result=PASS\n%s\n' "$counts"
      exit 0
    fi
    printf 'result=FAIL\n%s\nfindings=%s\n---\n%s\n' "$counts" "$(printf '%s\n' "$finds" | awk 'END { print NR }')" "$finds"
    exit 1 ;;

  -h|--help|"") sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//'; [ -n "$cmd" ] && exit 0; exit 64 ;;
  *) die "unknown command '$cmd' (home, init, list, status, path, set, check, seed, log)" ;;
esac
