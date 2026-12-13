#!/usr/bin/env sh
# Script test suite for the featuretale plugin: tracker.sh, check-branch.sh, git-host.sh,
# find-features.sh. Runs in a temp directory; needs only git, sh and awk.
#
#   sh tests/run-tests.sh

set -u

HERE=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
S="$HERE/../plugins/featuretale/scripts"
WORK=$(mktemp -d 2>/dev/null || { d="${TMPDIR:-/tmp}/featuretale-tests.$$"; mkdir -p "$d"; printf '%s' "$d"; })
trap 'rm -rf "$WORK"' EXIT INT TERM

pass=0; fail=0
ok()   { pass=$((pass + 1)); printf '  ok   %s\n' "$1"; }
bad()  { fail=$((fail + 1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       %s\n' "$2"; return 0; }
# expect_rc <expected rc> <name> <command...>
expect_rc() {
  want=$1; name=$2; shift 2
  out=$("$@" 2>&1); rc=$?
  if [ "$rc" = "$want" ]; then ok "$name"; else bad "$name" "rc=$rc (want $want): $out"; fi
}
# expect_eq <expected> <actual> <name>
expect_eq() { if [ "$1" = "$2" ]; then ok "$3"; else bad "$3" "want '$1', got '$2'"; fi; }

T() { sh "$S/tracker.sh" "$@"; }

new_repo() { # new_repo <dir> <remote-url>
  mkdir -p "$1" && cd "$1" || exit 1
  git init -q -b main 2>/dev/null || { git init -q && git checkout -q -b main; }
  git config user.email test@example.com; git config user.name test; git config core.autocrlf false
  echo "app" > README.md; git add . && git commit -qm init
  [ -n "${2:-}" ] && git remote add origin "$2"
  return 0
}

export FEATURETALE_TODAY=2026-12-09

echo "tracker.sh"
new_repo "$WORK/product" https://gitlab.com/example/app.git
export FEATURETALE_REPO_ROOT="$WORK/product"
F=one-to-one-voice-calling

expect_rc 0 "init creates tracker" T init "$F" --owner "@priya" --ticket ZY-1
expect_rc 1 "init refuses to overwrite" T init "$F" --owner "@priya"
expect_rc 1 "init rejects bad slug" T init "Bad_Slug" --owner x
expect_eq "brd" "$(T get $F current_stage)" "starts at brd"
expect_eq "draft" "$(T get $F brd)" "brd starts as draft"
expect_eq "ZY-1" "$(T get $F ticket)" "ticket recorded"
expect_rc 0 "fresh tracker validates" T validate "$F"

expect_rc 2 "hld gated on brd" T set "$F" hld draft
expect_rc 1 "approval needs --by" T set "$F" brd approved
expect_rc 1 "invalid status rejected" T set "$F" brd done
expect_rc 1 "unknown stage rejected" T set "$F" qa draft
expect_rc 0 "brd self-approved" T set "$F" brd approved --by "@priya" --self
expect_eq "true" "$(T get $F brd.self_approved)" "self-approval recorded"
expect_eq "ux" "$(T get $F current_stage)" "current_stage advances to ux"
expect_rc 2 "hld gated on ux" T set "$F" hld draft
expect_rc 1 "ux not_needed needs --reason" T set "$F" ux not_needed --by "@priya"
expect_rc 1 "ux not_needed needs --by" T set "$F" ux not_needed --reason "api only"
expect_rc 1 "ux cannot be skipped (not_needed is the only way out)" T set "$F" ux skipped --by x --reason y
expect_rc 0 "ux draft" T set "$F" ux draft --owner "@dia"
expect_rc 0 "ux approved" T set "$F" ux approved --by "@dia"
expect_eq "hld" "$(T get $F current_stage)" "current_stage advances to hld"
expect_rc 2 "cannot approve a not_started stage" T set "$F" hld approved --by "@ravi"
expect_rc 0 "hld draft" T set "$F" hld draft --owner "@arun"
expect_eq "@arun" "$(T get $F hld.owner)" "stage owner recorded"
expect_rc 0 "hld approved" T set "$F" hld approved --by "@ravi"
expect_rc 0 "lld override is allowed and logged" T set "$F" plan draft --override "spike: plan in parallel"
grep -q "OVERRIDE set plan=draft while lld=not_started" "$WORK/product/architectures/$F/tracker.md" \
  && ok "override written to log" || bad "override written to log"
expect_rc 0 "validate accepts logged override" T validate "$F"
expect_rc 0 "lld draft" T set "$F" lld draft
expect_rc 0 "lld approved" T set "$F" lld approved --by "@meena"

expect_rc 0 "task add" T task "$F" T1 todo --title "Signalling | call model" --owner "@arun"
expect_rc 0 "task add 2" T task "$F" T2 todo --title "TURN config"
expect_rc 1 "unknown task without title" T task "$F" T9 todo
expect_rc 2 "task start gated on plan" T task "$F" T1 in_progress
expect_rc 0 "plan approved" T set "$F" plan approved --by "@ravi"
expect_eq "execution" "$(T get $F current_stage)" "current_stage execution"
expect_rc 1 "blocked needs reason" T task "$F" T2 blocked
expect_rc 1 "bad sha rejected" T task "$F" T1 done --commit "not-a-sha"
expect_rc 0 "task done with commit" T task "$F" T1 done --commit a1b2c3d
expect_rc 0 "task blocked with reason" T task "$F" T2 blocked --reason "waiting on infra creds"
expect_eq "1" "$(T get $F execution.tasks_done)" "tasks_done counted"
expect_eq "2" "$(T get $F execution.tasks_total)" "tasks_total counted"
expect_eq "in_progress" "$(T get $F execution)" "execution in_progress after first task"
expect_eq "T2" "$(T tasks $F --status blocked | cut -f1)" "tasks --status filter"
expect_eq "Signalling / call model" "$(T tasks $F | head -n 1 | cut -f2)" "pipe in title escaped"
expect_rc 0 "validate mid-execution" T validate "$F"
expect_rc 2 "review gated on execution done" T set "$F" review in_progress
expect_rc 0 "task done clears reason" T task "$F" T2 done --commit b2c3d4e
expect_eq "" "$(T tasks $F | awk -F '\t' '$1 == "T2" { print $6 }')" "blocked reason cleared on done"
expect_rc 0 "execution done" T set "$F" execution done
expect_eq "review" "$(T get $F current_stage)" "current_stage review"
expect_rc 0 "review in progress" T set "$F" review in_progress
expect_rc 0 "review NO-GO" T set "$F" review changes_requested --by "@dev"
expect_eq "execution" "$(T get $F current_stage)" "NO-GO returns to execution"
expect_eq "in_progress" "$(T get $F execution)" "execution reopened"
expect_rc 0 "fix task added" T task "$F" F1 todo --title "Fix missing AC-3 test"
expect_rc 0 "validate after NO-GO" T validate "$F"
expect_rc 0 "fix task done" T task "$F" F1 done --commit c3d4e5f
expect_rc 0 "execution done again" T set "$F" execution done
expect_rc 0 "review GO" T set "$F" review approved --by "@dev"
expect_rc 0 "close" T close "$F" --by "@dev"
expect_eq "done" "$(T get $F current_stage)" "closed"
expect_rc 0 "validate closed feature" T validate "$F"

echo "tracker.sh: change control"
G=missed-call-push-notification
T init "$G" --owner "@po" >/dev/null
T set "$G" brd approved --by "@po" >/dev/null 2>&1 || true
T set "$G" brd in_review >/dev/null; T set "$G" brd approved --by "@po" >/dev/null
T set "$G" ux not_needed --by "@po" --reason "push only, no screens" >/dev/null
T set "$G" hld draft >/dev/null; T set "$G" hld approved --by "@tl" >/dev/null
T set "$G" lld draft >/dev/null; T set "$G" lld approved --by "@dev" >/dev/null
expect_rc 0 "reopen hld" T set "$G" hld in_review
expect_eq "hld" "$(T get $G current_stage)" "reopen moves current_stage back"
expect_rc 0 "stale from hld" T stale "$G" --from hld
expect_eq "stale" "$(T get $G lld)" "lld marked stale"
expect_eq "not_started" "$(T get $G plan)" "not_started stages stay"
expect_rc 2 "plan gated while lld stale" T set "$G" plan draft
expect_rc 0 "hld re-approved" T set "$G" hld approved --by "@tl"
expect_rc 0 "lld re-confirmed from stale" T set "$G" lld approved --by "@dev"
expect_rc 0 "validate after change control" T validate "$G"

echo "tracker.sh: validation"
H=broken-tracker-example
T init "$H" --owner x >/dev/null
f="$WORK/product/architectures/$H/tracker.md"
sed 's/  hld: { status: not_started/  hld: { status: approved/' "$f" > "$f.x" && mv "$f.x" "$f"
expect_rc 3 "validate catches approval without approver / out-of-order" T validate "$H"
T init crlf-line-endings-check --owner x >/dev/null
c="$WORK/product/architectures/crlf-line-endings-check/tracker.md"
sed 's/$/\r/' "$c" > "$c.x" && mv "$c.x" "$c"
expect_eq "brd" "$(T get crlf-line-endings-check current_stage)" "reads CRLF trackers"
expect_rc 0 "writes to CRLF trackers" T set crlf-line-endings-check brd approved --by x
expect_rc 0 "CRLF tracker validates" T validate crlf-line-endings-check
expect_eq "brd" "$(sed -n '1,30p' "$WORK/product/architectures/$H/tracker.md" | T get - current_stage)" "get from stdin"

echo "tracker.sh: ux stage in older trackers"
O=older-tracker-no-ux
T init "$O" --owner x >/dev/null
of="$WORK/product/architectures/$O/tracker.md"
grep -v '^  ux: ' "$of" > "$of.x" && mv "$of.x" "$of"
T set "$O" brd in_review >/dev/null && T set "$O" brd approved --by po >/dev/null
expect_eq "not_needed" "$(T get $O ux)" "a tracker without a ux line reads ux as not_needed"
expect_rc 0 "hld can start in an older tracker" T set "$O" hld draft
expect_rc 0 "older tracker validates" T validate "$O"
expect_rc 0 "ux can still be opened in an older tracker" T set "$O" ux draft
grep -q '^  ux: { status: draft' "$of" && ok "the ux line is added after brd" || bad "the ux line is added after brd" "$(sed -n 1,15p "$of")"

echo "tracker.sh: skipped stages"
K=skip-straight-to-plan
T init "$K" --owner x >/dev/null
T set "$K" brd in_review >/dev/null && T set "$K" brd approved --by po >/dev/null
T set "$K" ux not_needed --by po --reason "backend only" >/dev/null
expect_rc 1 "skip needs --reason" T set "$K" hld skipped --by lead
expect_rc 1 "skip needs --by" T set "$K" hld skipped --reason "small"
expect_rc 1 "brd cannot be skipped" T set "$K" brd skipped --by x --reason y
expect_rc 1 "plan cannot be skipped" T set "$K" plan skipped --by x --reason y
expect_rc 2 "lld cannot be skipped before hld is settled" T set "$K" lld skipped --by lead --reason y
expect_rc 0 "hld skipped with name and reason" T set "$K" hld skipped --by lead --reason "one module, no new components"
expect_eq "lld" "$(T get $K current_stage)" "skip advances current_stage"
expect_rc 0 "lld skipped too (brd straight to plan)" T set "$K" lld skipped --by lead --reason "plan lists the interfaces"
expect_rc 0 "plan can start after skipped stages" T set "$K" plan draft
expect_rc 0 "tracker with skipped stages validates" T validate "$K"
grep -q "hld skipped by lead. Reason: one module" "$WORK/product/architectures/$K/tracker.md" && ok "skip reason logged" || bad "skip reason logged"
T stale "$K" --from brd >/dev/null
expect_eq "skipped" "$(T get $K hld)" "stale leaves skipped stages alone"
expect_eq "not_needed" "$(T get $K ux)" "stale leaves ux not_needed alone"
grep -q "ux not needed (no UI), decided by po. Reason: backend only" "$WORK/product/architectures/$K/tracker.md" && ok "ux not_needed reason logged" || bad "ux not_needed reason logged"
T set "$K" plan in_review >/dev/null; T set "$K" plan approved --by lead >/dev/null
T set "$K" hld draft >/dev/null 2>&1
expect_eq "draft" "$(T get $K hld)" "a skipped stage can be reopened as draft"
L=skip-approved-stage-check
T init "$L" --owner x >/dev/null
T set "$L" brd in_review >/dev/null && T set "$L" brd approved --by po >/dev/null
T set "$L" ux not_needed --by po --reason "no UI" >/dev/null
T set "$L" hld in_review >/dev/null && T set "$L" hld approved --by lead >/dev/null
expect_rc 2 "an approved stage cannot be skipped" T set "$L" hld skipped --by lead --reason y

echo "tracker.sh: red-check"
R=red-evidence-check
T init "$R" --owner x >/dev/null
for st in brd ux hld lld plan; do T set "$R" $st in_review >/dev/null; T set "$R" $st approved --by x >/dev/null; done
expect_rc 2 "red-check with no done tasks is NOT-EVALUATED" T red-check "$R"
T task "$R" T1 todo --title one >/dev/null; T task "$R" T2 todo --title two >/dev/null
T log "$R" "T1 red: AC-1 failing (no handler)" >/dev/null
T task "$R" T1 done --commit abc1234 >/dev/null
expect_rc 0 "red logged for every done task is PASS" T red-check "$R"
T task "$R" T2 done --commit abc1235 >/dev/null
expect_rc 1 "done task without red evidence is FAIL" T red-check "$R"
T red-check "$R" | grep -q "^T2	missing" && ok "red-check names the task" || bad "red-check names the task"
T log "$R" "T2 red: not observed (tests written after partial code)" >/dev/null
expect_rc 2 "red not observed is NOT-EVALUATED" T red-check "$R"

echo "tracker.sh: optional loadtest stage"
L=loadtest-demo
T init "$L" --owner a >/dev/null
expect_eq "not_started" "$(T get $L loadtest)" "loadtest starts not_started"
expect_rc 2 "loadtest gated on execution done" T set "$L" loadtest in_progress
expect_rc 0 "loadtest can be skipped any time (with name and reason)" T set "$L" loadtest skipped --by lead --reason "no perf targets"
expect_rc 0 "loadtest reopened" T set "$L" loadtest not_started
for st in brd ux hld lld plan; do [ $st = brd ] || T set "$L" $st draft >/dev/null; T set "$L" $st approved --by a >/dev/null; done
T task "$L" T1 done --title one >/dev/null; T set "$L" execution done >/dev/null
expect_rc 0 "review can start with loadtest not_started (optional)" T set "$L" review in_progress
expect_rc 0 "review back to not_started" T set "$L" review not_started
expect_rc 0 "loadtest in_progress after execution done" T set "$L" loadtest in_progress
expect_eq "loadtest" "$(T get $L current_stage)" "current_stage is loadtest while it runs"
expect_rc 2 "review blocked while loadtest in_progress" T set "$L" review in_progress
expect_rc 0 "loadtest changes_requested" T set "$L" loadtest changes_requested --by lead
expect_eq "in_progress" "$(T get $L execution)" "loadtest findings send execution back"
expect_rc 2 "review blocked while loadtest changes_requested" T set "$L" review in_progress
T task "$L" L1 done --title "add index" >/dev/null; T set "$L" execution done >/dev/null
T set "$L" loadtest in_progress >/dev/null
expect_rc 1 "loadtest approval needs --by" T set "$L" loadtest approved
expect_rc 0 "loadtest approved" T set "$L" loadtest approved --by lead
expect_eq "review" "$(T get $L current_stage)" "approved loadtest moves on to review"
expect_rc 0 "tracker with loadtest validates" T validate "$L"
T task "$L" F1 in_progress --title "review fix" >/dev/null
expect_eq "stale" "$(T get $L loadtest)" "code change after sign-off marks loadtest stale"
T task "$L" F1 done >/dev/null; T set "$L" execution done >/dev/null
expect_rc 2 "review blocked while loadtest stale" T set "$L" review in_progress
expect_rc 0 "review override logged" T set "$L" review in_progress --override "fix touched only a log line"
T set "$L" review not_started >/dev/null
expect_rc 0 "stale loadtest re-confirmed" T set "$L" loadtest approved --by lead
T stale "$L" --from lld >/dev/null
expect_eq "stale" "$(T get $L loadtest)" "design change marks loadtest stale"
# A tracker from before 0.4.0 has no loadtest line
O=old-tracker
T init "$O" --owner a >/dev/null
OF=$(T path "$O"); grep -v '^  loadtest:' "$OF" > "$OF.x" && mv "$OF.x" "$OF"
expect_eq "not_started" "$(T get $O loadtest)" "old tracker reads loadtest as not_started"
expect_rc 0 "old tracker validates" T validate "$O"
expect_rc 0 "old tracker: skipping adds the loadtest line" T set "$O" loadtest skipped --by a --reason "internal tool"
grep -q '^  loadtest: { status: skipped' "$OF" && ok "loadtest line inserted" || bad "loadtest line inserted"
expect_rc 0 "old tracker validates after insert" T validate "$O"

echo "check-branch.sh"
CB() { sh "$S/check-branch.sh" "$@"; }
expect_eq "$(printf 'feature\tone-to-one-voice-calling')" "$(CB feature/one-to-one-voice-calling)" "parses feature branch"
expect_eq "$(printf 'bugfix\tPROJ-123\tcall-drops-on-wifi')" "$(CB bugfix/PROJ-123-call-drops-on-wifi)" "parses bugfix with ticket key"
expect_eq "$(printf 'bugfix\t42\tlogin-loop')" "$(CB bugfix/42-login-loop)" "parses bugfix with number"
expect_rc 1 "rejects main" CB main
expect_rc 1 "rejects feature/Bad_Name" CB feature/Bad_Name
expect_rc 0 "slug ok" CB --slug one-to-one-voice-calling
expect_rc 1 "slug too short" CB --slug calls
expect_rc 1 "slug too long" CB --slug a-b-c-d-e-f
expect_rc 1 "slug with ticket number" CB --slug zy-1234-voice-calls
expect_rc 0 "bugfix slug 2 words" CB --slug login-loop --kind bugfix

# --git-state: unfinished merge / conflicts
new_repo "$WORK/state" ""
expect_rc 0 "git-state ok on a clean repo" CB --git-state
git switch -qc other && echo "theirs" > README.md && git commit -qam theirs && git switch -q main
echo "ours" > README.md && git commit -qam ours
git merge -q other >/dev/null 2>&1
expect_rc 1 "git-state reports merge conflict" CB --git-state
CB --git-state | grep -q "merge in progress" && ok "git-state names the merge" || bad "git-state names the merge"
CB --git-state | grep -q "unmerged files: README.md" && ok "git-state lists unmerged files" || bad "git-state lists unmerged files"
git merge --abort
expect_rc 0 "git-state ok after abort" CB --git-state

# --merged: docs on the base branch, any merge style
git switch -qc feature/squash-merged-thing
mkdir -p architectures/squash-merged-thing && echo "t" > architectures/squash-merged-thing/tracker.md
git add . && git commit -qm "docs" && git switch -q main
expect_rc 1 "not merged yet" CB --merged feature/squash-merged-thing main
git merge -q --squash feature/squash-merged-thing >/dev/null && git commit -qm "squash"
expect_rc 0 "squash merge detected" CB --merged feature/squash-merged-thing main
git switch -qc bugfix/42-login-loop
mkdir -p architectures/bugfixes/42-login-loop && echo "b" > architectures/bugfixes/42-login-loop/bugfix.md
git add . && git commit -qm "fix" && git switch -q main
expect_rc 1 "bugfix not merged yet" CB --merged bugfix/42-login-loop main
git merge -q --no-ff bugfix/42-login-loop -m merge >/dev/null
expect_rc 0 "bugfix merge detected" CB --merged bugfix/42-login-loop main
expect_rc 1 "--merged rejects non-flow branch" CB --merged main main

echo "git-host.sh"
cd "$WORK/product" || exit 1
expect_eq gitlab "$(sh "$S/git-host.sh" host)" "gitlab detected"
expect_eq MR "$(sh "$S/git-host.sh" term)" "gitlab says MR"
expect_eq glab "$(sh "$S/git-host.sh" cli)" "gitlab uses glab"
git remote set-url origin git@github.com:example/app.git
expect_eq github "$(sh "$S/git-host.sh" host)" "github detected"
expect_eq PR "$(sh "$S/git-host.sh" term)" "github says PR"
mkdir -p architectures && printf -- '---\nbase_branch: develop\ngit_host: gitlab\n---\n' > architectures/_project.md
expect_eq gitlab "$(sh "$S/git-host.sh" host)" "_project.md git_host wins"
expect_eq develop "$(sh "$S/git-host.sh" base)" "_project.md base_branch"
case "$(sh "$S/git-host.sh" pr-command 'feat: x' body.md)" in
  "glab mr create --target-branch 'develop'"*) ok "pr-command prints glab command" ;;
  *) bad "pr-command prints glab command" ;;
esac

echo "find-features.sh"
unset FEATURETALE_REPO_ROOT
new_repo "$WORK/origin" ""
git switch -qc feature/remote-only-feature-x
FEATURETALE_REPO_ROOT="$WORK/origin" T init remote-only-feature-x --owner r >/dev/null
git add . && git commit -qm "docs" && git switch -q main
new_repo "$WORK/clone" ""
git remote add origin "$WORK/origin" && git fetch -q origin
git switch -qc feature/local-planned-feature
FEATURETALE_REPO_ROOT="$WORK/clone" T init local-planned-feature --owner l >/dev/null
for st in brd ux hld lld; do
  FEATURETALE_REPO_ROOT="$WORK/clone" T set local-planned-feature $st in_review >/dev/null
  FEATURETALE_REPO_ROOT="$WORK/clone" T set local-planned-feature $st approved --by x >/dev/null
done
FEATURETALE_REPO_ROOT="$WORK/clone" T set local-planned-feature plan draft >/dev/null
FEATURETALE_REPO_ROOT="$WORK/clone" T set local-planned-feature plan approved --by x >/dev/null
git add . && git commit -qm "docs" && git switch -q main
out=$(sh "$S/find-features.sh" --format tsv)
printf '%s\n' "$out" | grep -q "^local-planned-feature	feature/local-planned-feature	local	feature	execution	approved" \
  && ok "finds local feature branch" || bad "finds local feature branch" "$out"
printf '%s\n' "$out" | grep -q "^remote-only-feature-x	feature/remote-only-feature-x	remote:origin	feature	brd" \
  && ok "finds remote-only feature branch" || bad "finds remote-only feature branch" "$out"
planned=$(sh "$S/find-features.sh" --planned --format tsv | cut -f1)
expect_eq "local-planned-feature" "$planned" "--planned filters to approved plans"
git switch -q feature/local-planned-feature
FEATURETALE_REPO_ROOT="$WORK/clone" T task local-planned-feature T1 in_progress --title "uncommitted" >/dev/null
expect_eq "0/1" "$(sh "$S/find-features.sh" --slug local-planned-feature --format tsv | cut -f7)" "reads working tree on current branch"

echo "changed-coverage.sh"
CC() { sh "$S/changed-coverage.sh" "$@"; }
new_repo "$WORK/cov" ""
mkdir -p src architectures
printf 'line1\nline2\nline3\n' > src/a.js
git add . && git commit -qm base
git switch -qc feature/coverage-check-example
printf 'line1\nline2\nline3\nnew4\nnew5\nnew6\nnew7\n// comment8\n' > src/a.js
printf 'x\n' > src/untested.js
printf 'doc\n' > architectures/notes.md
git add . && git commit -qm change
mkdir -p coverage
# new lines 4..8: 4,5,6 hit; 7 missed; 8 has no DA (comment). Windows-style absolute SF path.
root_win=$(git rev-parse --show-toplevel | sed 's#/#\\#g')
printf 'TN:\nSF:%s\\src\\a.js\nDA:1,1\nDA:4,3\nDA:5,1\nDA:6,2\nDA:7,0\nend_of_record\n' "$root_win" > coverage/lcov.info
printf -- '---\nbase_branch: main\ngate_changed_line_coverage: 70\ncoverage_detail: "coverage/lcov.info"\nac_test_level: integration\n---\n' > architectures/_project.md
out=$(CC); rc=$?
expect_eq 0 "$rc" "coverage PASS exits 0"
expect_eq "result=PASS" "$(printf '%s\n' "$out" | sed -n 1p)" "coverage PASS from profile gate"
expect_eq "pct=75.0" "$(printf '%s\n' "$out" | grep '^pct=')" "3 of 4 executable changed lines"
expect_eq "unmeasured=src/untested.js" "$(printf '%s\n' "$out" | grep '^unmeasured=')" "unmeasured lists source only"
expect_rc 1 "coverage FAIL below --gate" CC --gate 90
expect_rc 2 "no lcov is NOT-EVALUATED" CC --lcov coverage/missing.info
printf 'TN:\nSF:src/a.js\nend_of_record\n' > coverage/summary-only.info
expect_rc 2 "lcov without DA is NOT-EVALUATED" CC --lcov coverage/summary-only.info
printf 'TN:\nSF:src/a.js\nDA:1,1\nDA:2,1\nend_of_record\n' > coverage/rel.info
expect_rc 2 "no executable changed lines is NOT-EVALUATED" CC --lcov coverage/rel.info
printf 'TN:\nSF:src/a.js\nDA:4,1\nDA:5,1\nDA:6,1\nDA:7,1\nend_of_record\n' > coverage/rel2.info
expect_eq "result=PASS" "$(CC --lcov coverage/rel2.info --gate 100 | sed -n 1p)" "relative SF paths match"
printf 'z\n' >> src/a.js
expect_eq "total=4" "$(CC --lcov coverage/rel2.info | grep '^total=')" "committed diff ignores worktree"
expect_eq "total=4" "$(CC --lcov coverage/rel2.info --worktree | grep '^total=')" "worktree adds only instrumented lines"
git checkout -q -- src/a.js

echo "ac-coverage.sh"
AC() { sh "$S/ac-coverage.sh" "$@"; }
mkdir -p test
printf '**AC-1:** a\n**AC-2:** b\nSee AC-10 in table\n**AC-10:** c\n' > architectures/brd.md
printf "test('AC-1: does a', () => {})\ntest('AC-10: does c', () => {})\n" > test/a.test.js
printf "// AC-2: mentioned outside a test file\n" > src/notes.js
out=$(AC architectures/brd.md); rc=$?
expect_eq 1 "$rc" "missing AC exits 1"
expect_eq "missing=AC-2" "$(printf '%s\n' "$out" | grep '^missing=')" "AC-2 missing (non-test file ignored)"
expect_eq "level=integration" "$(printf '%s\n' "$out" | grep '^level=')" "reports ac_test_level"
expect_eq "AC-10	found	test/a.test.js:2" "$(printf '%s\n' "$out" | grep '^AC-10')" "AC-10 not confused with AC-1"
printf "it('AC-2: does b')\n" > test/new_untracked.spec.js
expect_rc 0 "untracked test files count" AC architectures/brd.md
printf 'no criteria here\n' > architectures/empty.md
expect_rc 2 "spec without ACs is NOT-EVALUATED" AC architectures/empty.md
expect_rc 1 "bug test missing" AC --bug PROJ-7
printf "test('BUG-PROJ-7: repro', () => {})\n" > test/bug.test.js
expect_rc 0 "bug test found" AC --bug PROJ-7

echo "profile-check.sh"
PC() { sh "$S/profile-check.sh"; }
ver=$(sed -n 's/.*"version"[ \t]*:[ \t]*"\([^"]*\)".*/\1/p' "$S/../.claude-plugin/plugin.json" | head -n 1)
git add -A && git commit -qm wip
# A service context whose evidence exists; route and event names are not paths.
svc() { # svc <updated> <evidence>
  printf -- '---\nupdated: %s\nservice: app\n---\n\n| Interface | Kind | Consumers (known) | Evidence |\n| --- | --- | --- | --- |\n| `PATCH /users/:id/status` | HTTP | admin | `%s` |\n| `user.deactivated` | event | unknown | `README.md:1` |\n\n- Configuration: `DATABASE_URL` (`config/app.env`)\n' "$1" "$2" > architectures/_service.md
}
svc 2999-01-01 "README.md:3"
printf -- '---\nfeaturetale_version: %s\nupdated: 2999-01-01\ncoverage_detail: ""\nac_test_level: integration\n---\n' "$ver" > architectures/_project.md
expect_rc 0 "current profile is OK" PC
printf -- '---\nfeaturetale_version: 0.0.1\nupdated: 2999-01-01\ncoverage_detail: ""\nac_test_level: integration\n---\n' > architectures/_project.md
PC | grep -q "installed plugin is $ver" && ok "version drift warned" || bad "version drift warned"
printf -- '---\nfeaturetale_version: %s\nupdated: 2999-01-01\n---\n' "$ver" > architectures/_project.md
expect_eq 2 "$(PC | grep -c 'profile is out of date')" "missing keys warned"
printf -- '---\nfeaturetale_version: %s\nupdated: 2000-01-01\ncoverage_detail: ""\nac_test_level: integration\n---\n' "$ver" > architectures/_project.md
printf '{}\n' > package.json && git add package.json && git commit -qm "add package.json"
PC | grep -q "build/test/CI files changed" && ok "stale profile warned" || bad "stale profile warned"
printf -- '---\nfeaturetale_version: %s\nupdated: 2999-01-01\ncoverage_detail: "{{x}}"\nac_test_level: sometimes\n---\n' "$ver" > architectures/_project.md
out=$(PC)
printf '%s\n' "$out" | grep -q placeholders && ok "placeholders warned" || bad "placeholders warned"
printf '%s\n' "$out" | grep -q "ac_test_level 'sometimes'" && ok "bad ac_test_level warned" || bad "bad ac_test_level warned"
printf -- '---\nfeaturetale_version: %s\nupdated: 2999-01-01\ncoverage_detail: ""\nac_test_level: integration\nauto_invoke: always\n---\n' "$ver" > architectures/_project.md
PC | grep -q "auto_invoke 'always'" && ok "bad auto_invoke warned" || bad "bad auto_invoke warned"
printf -- '---\nfeaturetale_version: %s\nupdated: 2999-01-01\ncoverage_detail: ""\nac_test_level: integration\nauto_invoke: suggest\n---\n' "$ver" > architectures/_project.md
expect_rc 0 "valid auto_invoke is OK" PC
svc 2999-01-01 "src/gone.ts:12"
PC | grep -q "no longer exists: src/gone.ts" && ok "_service.md: missing evidence warned" || bad "_service.md: missing evidence warned"
svc 2000-01-01 "README.md:3"
PC | grep -q "_service.md updated 2000-01-01, but its evidence files changed" && ok "_service.md: changed evidence warned" || bad "_service.md: changed evidence warned"
svc 2999-01-01 "README.md:3, package.json"
expect_rc 0 "_service.md: several evidence paths, routes and event names ignored" PC
rm architectures/_service.md
PC | grep -q "no architectures/_service.md" && ok "_service.md: missing file warned" || bad "_service.md: missing file warned"
rm architectures/_project.md
expect_rc 2 "missing profile exits 2" PC

echo "code-check.sh"
CC() { sh "$S/code-check.sh" "$@"; }
new_repo "$WORK/codecheck" ""
mkdir -p src tools architectures
printf 'old\n' > src/old.js
cat > tools/fake-cc.sh <<'FAKE'
max=$1; shift; rc=0
for f in "$@"; do n=$(grep -n COMPLEX "$f" | head -1 | cut -d: -f1); [ -n "$n" ] && { echo "$f:$n:1 complexity 7 > $max"; rc=1; }; done
exit $rc
FAKE
printf '[ -f src/cycle ] && { cat src/cycle; exit 1; }\nexit 0\n' > tools/fake-deps.sh
printf -- '---\nbase_branch: main\ncomplexity_max: 5\ncmd_complexity: "sh tools/fake-cc.sh <max> <files>"\ncmd_dep_check: "sh tools/fake-deps.sh"\n---\n' > architectures/_project.md
git add . && git commit -qm init && git switch -qc feature/code-check-demo
expect_rc 2 "complexity with no changed source is NOT-EVALUATED" CC complexity
printf 'simple\n' > src/a.js && git add . && git commit -qm a
expect_rc 0 "complexity within limit is PASS" CC complexity
printf 'COMPLEX\n' > "src/b c.ts"
expect_rc 1 "complexity above limit is FAIL (worktree)" CC complexity --worktree
CC complexity --worktree | grep -q "^src/b c.ts:1:1 complexity 7 > 5" && ok "names the file and substitutes <max>" || bad "names the file and substitutes <max>"
expect_rc 0 "no cycles is PASS" CC deps
printf 'old.js > other.js > old.js\n' > src/cycle
expect_rc 2 "pre-existing cycle is NOT-EVALUATED" CC deps
printf 'src/a.js > old.js > src/a.js\n' > src/cycle
expect_rc 1 "cycle through a changed file is FAIL" CC deps
sed 's/cmd_complexity: .*/cmd_complexity: "nosuchtool <files>"/' architectures/_project.md > p.x && mv p.x architectures/_project.md
expect_rc 2 "missing complexity tool is NOT-EVALUATED" CC complexity
echo 'echo "src/a.js:1:1: x is unused [Error/no-unused-vars]"; exit 1' > tools/lint.sh
printf -- '---\nbase_branch: main\ncomplexity_max: 5\ncmd_complexity: "sh tools/lint.sh <files>"\ncomplexity_match: "complexity"\ncmd_dep_check: "sh tools/fake-deps.sh"\n---\n' > architectures/_project.md
expect_rc 0 "complexity_match ignores unrelated lint errors" CC complexity
echo 'echo "src/a.js:1:1: fn has a complexity of 7 [Error/complexity]"; exit 1' > tools/lint.sh
expect_rc 1 "complexity_match keeps complexity findings" CC complexity
# Windows: tools print native absolute paths (backslashes, drive letter, any case).
echo 'echo "D:\\Work\\Repo\\SRC\\a.js:1:8: Function x has a complexity of 15. [Error/complexity]"; exit 1' > tools/lint.sh
expect_rc 1 "Windows backslash path with complexity_match is FAIL, not PASS" CC complexity
CC complexity | grep -q 'D:\\Work\\Repo\\SRC\\a.js:1:8' && ok "reports the original Windows line" || bad "reports the original Windows line"
echo 'echo "Oops: config could not be loaded"; exit 2' > tools/lint.sh
expect_rc 2 "non-zero exit naming no changed file is NOT-EVALUATED, not PASS" CC complexity
printf -- '---\nbase_branch: main\ncomplexity_max: 5\ncmd_complexity: "sh tools/fake-cc.sh <max> <files>"\ncmd_dep_check: "sh tools/fake-deps.sh"\n---\n' > architectures/_project.md
printf 'C:\\repo\\src\\a.js -> C:\\repo\\src\\old.js -> C:\\repo\\src\\a.js\n' > src/cycle
expect_rc 1 "Windows path in a cycle through a changed file is FAIL" CC deps
rm src/cycle
sed '/cmd_dep_check/d' architectures/_project.md > p.x && mv p.x architectures/_project.md
expect_rc 2 "no cmd_dep_check is NOT-EVALUATED" CC deps
expect_rc 64 "unknown check is a usage error" CC lint

echo "code-check.sh comments"
new_repo "$WORK/comments" ""
mkdir -p src
cat > src/types.ts <<'TS'
export enum Kind {
  // Rings a callee whose app is closed.
  // An open app is rung over the socket.
  CALL_INCOMING = 'call.incoming',
}
// Builds the push copy for a notification.
function copyFor(kind: Kind) {
  switch (kind) {
    default:
      return { title: 'App' };
  }
}
TS
printf 'def total(items):\n    return sum(items)\n' > src/calc.py
git add . && git commit -qm init && git switch -qc feature/comments-check
expect_rc 2 "comments: no changed files is NOT-EVALUATED" CC comments
cat > src/types.ts <<'TS'
export enum Kind {
  // Rings a callee whose app is closed.
  // An open app is rung over the socket.
  CALL_INCOMING = 'call.incoming',
  // Someone asked to be called. Named call.request to sit beside friend.request.
  CALL_REQUEST = 'call.request',
}
const MUTED = {
  // Same marker, sharper reason: it is the only channel.
  [Kind.CALL_REQUEST]: '',
};
// Builds the push copy for a notification.
// Updated for T4: call requests added.
function copyFor(kind: Kind) {
  switch (kind) {
    // No time was agreed, so the copy must not suggest one.
    case Kind.CALL_REQUEST:
      return { title: 'Call request' };
    default:
      return { title: 'App' };
  }
}
TS
git commit -qam "call request"
CM=$(CC comments); rc=$?
expect_eq "1" "$rc" "comments: rule breaks are FAIL"
printf '%s\n' "$CM" | grep -q "^src/types.ts:5-5	entry,naming" && ok "comments: enum member comment and naming story" || bad "comments: enum member comment and naming story" "$CM"
printf '%s\n' "$CM" | grep -q "^src/types.ts:9-9	entry,comparison" && ok "comments: map entry comment with comparison" || bad "comments: map entry comment with comparison" "$CM"
printf '%s\n' "$CM" | grep -q "^src/types.ts:12-13	history,appended" && ok "comments: history appended to an existing comment" || bad "comments: history appended to an existing comment" "$CM"
printf '%s\n' "$CM" | grep -q "No time was agreed" && bad "comments: a one-line case comment is allowed" || ok "comments: a one-line case comment is allowed"
printf '%s\n' "$CM" | grep -q "Rings a callee" && bad "comments: untouched comments are ignored" || ok "comments: untouched comments are ignored"
printf 'def total(items):\n    # Sums the order lines before tax.\n    # Tax is added later by the invoice service because rates differ by region.\n    # It must not round here: rounding happens once per invoice.\n    # Previously rounded per line.\n    return sum(items)\n' > src/calc.py
printf '// Validates a refund before it reaches the payment provider.\nexport const x = 1;\n' > src/new.ts
CM=$(CC comments --worktree)
printf '%s\n' "$CM" | grep -q "^src/calc.py:2-5	long,history" && ok "comments: Python # comment over 3 lines with history (worktree)" || bad "comments: Python # comment over 3 lines with history (worktree)" "$CM"
printf '%s\n' "$CM" | grep -q "^src/new.ts:" && bad "comments: a good comment in a new untracked file passes" || ok "comments: a good comment in a new untracked file passes"
CM=$(CC comments --file src/calc.py); rc=$?
expect_eq "1" "$rc" "comments --file: one file against HEAD, no base branch"
printf '%s\n' "$CM" | grep -q "^src/calc.py:2-5	long,history" && ok "comments --file: lists that file's findings" || bad "comments --file: lists that file's findings" "$CM"
expect_rc 0 "comments --file: a clean untracked file is PASS" CC comments --file src/new.ts

echo "comment-hook.sh"
HK() { sh "$S/comment-hook.sh"; }
hook_json() { printf '{"tool_name":"Edit","tool_input":{"file_path":"%s","old_string":"x","new_string":"%s"}}' "$(pwd)/$1" "$2"; }
HO=$(hook_json src/calc.py '    # Sums the order lines before tax.\\n    return sum(items)' | HK 2>&1); rc=$?
expect_eq "2" "$rc" "hook: a rule-breaking comment in this edit is sent back (exit 2)"
printf '%s\n' "$HO" | grep -q "src/calc.py:2-5  \[long,history\]" && ok "hook: names the file, lines and rule" || bad "hook: names the file, lines and rule" "$HO"
hook_json src/calc.py "return sum(items)" | HK >/dev/null 2>&1; expect_eq "0" "$?" "hook: findings not in this edit stay quiet"
hook_json src/calc.py "Sums the order lines" | FEATURETALE_COMMENT_HOOK=off HK >/dev/null 2>&1; expect_eq "0" "$?" "hook: FEATURETALE_COMMENT_HOOK=off turns it off"
mkdir -p architectures && printf -- '---\ncomment_hook: off\n---\n' > architectures/_project.md
hook_json src/calc.py "Sums the order lines" | HK >/dev/null 2>&1; expect_eq "0" "$?" "hook: comment_hook: off in the profile turns it off"
rm -rf architectures
printf '{"tool_input":{"file_path":"%s/nowhere.ts"}}' "$WORK" | HK >/dev/null 2>&1; expect_eq "0" "$?" "hook: a file outside a repository is ignored"
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s","new_string":"return sum(items)"},"tool_response":{"originalFile":"# Sums the order lines before tax."}}' "$(pwd)/src/calc.py" | HK >/dev/null 2>&1
expect_eq "0" "$?" "hook: text only in tool_response (the original file) is not this edit"
printf 'export const cents = 100;\n// Formats a price for the invoice.\n// Rounds half up to cents.\nexport const fmt = 1;\n' > src/price.ts
printf '#!/bin/sh\n# tool.sh: usage\n#\n#   tool.sh run   runs it\n#   tool.sh stop  stops it\n#   tool.sh help  shows this\necho hi\n' > src/tool.sh
git add src/price.ts src/tool.sh && git commit -qm "price and tool"
printf 'export const cents = 100;\n// Formats a price for the invoice and the receipt.\n// Rounds half up to cents.\nexport const fmt = 1;\n' > src/price.ts
CM=$(CC comments --file src/price.ts)
printf '%s\n' "$CM" | grep -q "appended" && bad "comments: editing a comment line in place is not appended" "$CM" || ok "comments: editing a comment line in place is not appended"
printf 'export const cents = 100;\n// Formats a price for the invoice and the receipt.\n// Rounds half up to cents.\n// Used by checkout since the refund work.\nexport const fmt = 1;\n' > src/price.ts
CM=$(CC comments --file src/price.ts)
printf '%s\n' "$CM" | grep -q "appended" && ok "comments: a line added to an existing comment is still appended" || bad "comments: a line added to an existing comment is still appended" "$CM"
printf '#!/bin/sh\n# tool.sh: usage\n#\n#   tool.sh run   runs it\n#   tool.sh stop  stops it\n#   tool.sh help  shows this\n#   tool.sh list  lists them\necho hi\n' > src/tool.sh
CM=$(CC comments --file src/tool.sh)
printf '%s\n' "$CM" | grep -q "long" && bad "comments: a file header (usage) is not long" "$CM" || ok "comments: a file header (usage) is not long"
git checkout -q -- src/price.ts src/tool.sh

echo "product.sh"
PR() { FEATURETALE_PRODUCT_HOME="$WORK/products" sh "$S/product.sh" "$@"; }
cd "$WORK" || exit 1
expect_rc 64 "product: a slug that is not kebab-case is refused" PR init "Clinic Booking"
PR init clinic-booking >/dev/null
PD="$WORK/products/clinic-booking"
[ -d "$PD/features" ] && ok "product: init creates the product folder" || bad "product: init creates the product folder"
expect_rc 2 "product: an unknown product is MISSING" PR status no-such-product
cat > "$PD/product.md" <<'MD'
---
product: clinic-booking
status: draft
---
## 3. Target users
| ID | Persona / segment | Role | Context and need | How they cope today | Evidence |
| --- | --- | --- | --- | --- | --- |
| P1 | Receptionist | user | books by phone | paper diary | founder |
| P2 | Patient | user | wants to rebook | calls | founder |
## 4. Jobs to be done
| Persona | When... | I want to... | So that... |
| --- | --- | --- | --- |
| P1 | a patient calls | see free slots | the call is short |
## 8. Goals and success metrics
| ID | Goal | Metric | Target and timeframe | Evidence |
| --- | --- | --- | --- | --- |
| G1 | Faster booking | median booking time | < 60 s | assumption |
| G2 | Fewer no-shows | no-show rate | -30% | founder |
MD
cat > "$PD/product-design.md" <<'MD'
---
product: clinic-booking
status: draft
---
## 2. Use cases
| ID | Use case | Persona | Goals | Priority | Notes |
| --- | --- | --- | --- | --- | --- |
| UC1 | Receptionist books a patient | P1 | G1 | must | |
| UC2 | Patient gets a reminder | P2 | G2 | must | |
## 5. Features
| ID | Feature | Epic | Use cases | Slice | Depends on | Service / repo | Size | Ready |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| F1 | Slot search | Scheduling | UC1 | MVP | - | booking | M | yes |
| F2 | Reminders | Messaging | UC2 | MVP | F1 | notify | S | yes |
MD
expect_rc 3 "product: the design can't move before product.md is approved" PR set clinic-booking design in_review
expect_rc 3 "product: approving needs --by (a person approves)" PR set clinic-booking product approved
expect_rc 0 "product: product.md approved by a person" PR set clinic-booking product approved --by "Asha"
grep -q '^approved_by: Asha' "$PD/product.md" && ok "product: approver recorded in the front matter" || bad "product: approver recorded in the front matter"
grep -q 'product: draft -> approved by Asha' "$PD/log.md" && ok "product: status change logged" || bad "product: status change logged" "$(cat "$PD/log.md")"
expect_rc 0 "product: check passes when everything traces" PR check clinic-booking
PR set clinic-booking design in_review >/dev/null
expect_rc 3 "product: design approval refused without a CTO review" PR set clinic-booking design approved --by Asha
printf -- '---\nstatus: draft\n---\n# CTO review\n' > "$PD/cto-review.md"
expect_rc 3 "product: skipping the CTO review needs a reason" PR set clinic-booking cto skipped
PR set clinic-booking cto done --by "Ravi" >/dev/null
expect_eq "/product-ux clinic-booking" "$(PR status clinic-booking | sed -n 's/^next=//p')" "product: status names the next step (the UX review)"
printf -- '---
status: draft
---
# Product UX
' > "$PD/ux-design.md"
expect_rc 3 "product: design approval refused without a UX review" PR set clinic-booking design approved --by Asha
expect_rc 3 "product: skipping the UX review needs a reason" PR set clinic-booking ux skipped
PR set clinic-booking ux done --by "Dia" >/dev/null
expect_eq "/product-design clinic-booking (fold in the CTO and UX reviews and approve)" "$(PR status clinic-booking | sed -n 's/^next=//p')" "product: status names the next step"
# A gap: an unlinked feature, an unknown use case, a later dependency, an orphan goal.
cat >> "$PD/product-design.md" <<'MD'
| F3 | Analytics | Insights | | R2 | - | - | M | no |
| F4 | Waitlist | Scheduling | UC9 | MVP | F5 | booking | M | no |
| F5 | Payments | Billing | UC1 | R2 | - | billing | L | no |
MD
sed -i 's/| G2 | Fewer no-shows | no-show rate | -30% | founder |/| G2 | Fewer no-shows | no-show rate | -30% | founder |\n| G3 | Revenue | MRR | $5k | guess |/' "$PD/product.md"
CK=$(PR check clinic-booking); rc=$?
expect_eq "1" "$rc" "product: check FAILs on traceability gaps"
printf '%s\n' "$CK" | grep -q "^unlinked	F3	" && ok "product: feature with no use case" || bad "product: feature with no use case" "$CK"
printf '%s\n' "$CK" | grep -q "^unknown	F4	use case UC9" && ok "product: unknown use case" || bad "product: unknown use case" "$CK"
printf '%s\n' "$CK" | grep -q "^order	F4	is in MVP but depends on F5 in R2" && ok "product: MVP feature depending on a later slice" || bad "product: MVP feature depending on a later slice" "$CK"
printf '%s\n' "$CK" | grep -q "^uncovered	G3	" && ok "product: goal with no use case" || bad "product: goal with no use case" "$CK"
printf '%s\n' "$CK" | grep -q "^evidence	G3	" && ok "product: goal evidence must be founder, research or assumption" || bad "product: goal evidence must be founder, research or assumption" "$CK"
printf '%s\n' "$CK" | grep -q "P1" && bad "product: the Jobs table (persona column) is not read as persona rows" "$CK" || ok "product: the Jobs table (persona column) is not read as persona rows"
expect_rc 3 "product: design approval refused while the check fails" PR set clinic-booking design approved --by Asha
sed -i '/^| F3 \|^| F4 \|^| F5 \|^| G3 /d' "$PD/product-design.md" "$PD/product.md"
expect_rc 0 "product: design approved once CTO is done and the check passes" PR set clinic-booking design approved --by Asha
CK=$(PR check clinic-booking); rc=$?
printf '%s\n' "$CK" | grep -q "^seed	F1	" && ok "product: an approved design flags ready features with no seed" || bad "product: an approved design flags ready features with no seed" "$CK"
printf -- '---\nid: F1\nstatus: ready\n---\n' > "$PD/features/F1-slot-search.md"
printf -- '---\nid: F2\nstatus: ready\n---\n' > "$PD/features/F2-reminders.md"
expect_rc 0 "product: check passes once every ready feature has a seed" PR check clinic-booking
PR seed clinic-booking F1 brd --repo booking-service --feature slot-search >/dev/null
grep -q '^repo: booking-service' "$PD/features/F1-slot-search.md" && grep -q '^status: brd' "$PD/features/F1-slot-search.md" && ok "product: seed records its repo and status" || bad "product: seed records its repo and status" "$(cat "$PD/features/F1-slot-search.md")"
PR set clinic-booking design in_review >/dev/null
expect_eq "stale" "$(sed -n 's/^status: //p' "$PD/cto-review.md")" "product: reopening the approved design marks the CTO review stale"
expect_eq "stale" "$(sed -n 's/^status: //p' "$PD/ux-design.md")" "product: ...and the UX review"
PR set clinic-booking cto done --by Ravi >/dev/null
PR set clinic-booking ux done --by Dia >/dev/null
PR set clinic-booking design approved --by Asha >/dev/null
PR set clinic-booking product in_review >/dev/null
expect_eq "stale" "$(sed -n 's/^status: //p' "$PD/product-design.md")" "product: reopening product.md marks the approved design stale"
expect_eq "stale" "$(sed -n 's/^status: //p' "$PD/cto-review.md")" "product: ...and its CTO review"
PR set clinic-booking product approved --by Asha >/dev/null
PR list | grep -q "^clinic-booking	product=approved	design=stale	cto=stale	ux=stale	seeds=2" && ok "product: list shows every doc status" || bad "product: list shows every doc status" "$(PR list)"

echo "ux-check.sh and UX criteria"
UXK() { sh "$S/ux-check.sh" "$@"; }
new_repo "$WORK/uxrepo" ""
mkdir -p architectures/booking/ux src
cat > architectures/booking/ux.md <<'MD'
## 3. Screens
| ID | Screen | Purpose | Stories | Mockup | States | Components reused |
| --- | --- | --- | --- | --- | --- | --- |
| SC1 | Booking form | book a slot | US-1 | ux/sc1-booking.html | default, loading, error | Button |
| SC2 | Confirmation | see the booking | US-1 | ux/sc2-confirm.html | default | Card |
## 6. UX criteria
| ID | Criterion | Screens | How it is checked | Source |
| --- | --- | --- | --- | --- |
| UX-1 | Submit is disabled until the form is valid | SC1 | component test | brd AC-1 |
| UX-2 | The confirmation shows the slot time | SC2 | component test | brd AC-2 |
MD
mock() { printf '<!doctype html><html><body>%s</body></html>\n' "$2" > "architectures/booking/ux/$1"; }
mock sc1-booking.html '<section data-state="default"></section><section data-state="loading"></section><section data-state="error"></section>'
mock sc2-confirm.html '<section data-state="default"></section>'
expect_rc 0 "ux-check: spec and mockups agree" UXK architectures/booking/ux.md
mock sc1-booking.html '<section data-state="default"></section><section data-state="loading"></section>'
UO=$(UXK architectures/booking/ux.md); rc=$?
expect_eq "1" "$rc" "ux-check: a missing state is FAIL"
printf '%s\n' "$UO" | grep -q "^state	SC1	state 'error' is not in" && ok "ux-check: names the screen and the state" || bad "ux-check: names the screen and the state" "$UO"
mock sc1-booking.html '<link href="https://cdn.example.com/x.css"><section data-state="default"></section><section data-state="loading"></section><section data-state="error"></section>'
UXK architectures/booking/ux.md | grep -q "^offline	SC1" && ok "ux-check: a mockup that loads from the network is flagged" || bad "ux-check: a mockup that loads from the network is flagged"
mock sc1-booking.html '<section data-state="default"></section><section data-state="loading"></section><section data-state="error"></section>'
rm architectures/booking/ux/sc2-confirm.html; mock sc9-old.html '<section data-state="default"></section>'
UO=$(UXK architectures/booking/ux.md)
printf '%s\n' "$UO" | grep -q "^mockup	SC2	mockup ux/sc2-confirm.html does not exist" && ok "ux-check: a missing mockup file" || bad "ux-check: a missing mockup file" "$UO"
printf '%s\n' "$UO" | grep -q "^orphan	-	ux/sc9-old.html" && ok "ux-check: a mockup no screen lists" || bad "ux-check: a mockup no screen lists" "$UO"
mock sc2-confirm.html '<section data-state="default"></section>'; rm architectures/booking/ux/sc9-old.html
sed -i 's/| UX-2 | The confirmation shows the slot time | SC2 |/| UX-2 | The confirmation shows the slot time | SC7 |/' architectures/booking/ux.md
UO=$(UXK architectures/booking/ux.md)
printf '%s\n' "$UO" | grep -q "^unknown	UX-2	screen SC7" && ok "ux-check: a criterion naming an unknown screen" || bad "ux-check: a criterion naming an unknown screen" "$UO"
printf '%s\n' "$UO" | grep -q "^uncovered	SC2	" && ok "ux-check: a screen with no UX criterion" || bad "ux-check: a screen with no UX criterion" "$UO"
expect_rc 0 "ux-check --product skips the criteria checks" UXK architectures/booking/ux.md --product
sed -i 's/| SC7 |/| SC2 |/' architectures/booking/ux.md
printf "it('UX-1: submit is disabled until valid', () => {});\n" > src/booking.spec.ts
git add . && git commit -qm ux
AO=$(sh "$S/ac-coverage.sh" architectures/booking/ux.md); rc=$?
expect_eq "1" "$rc" "ac-coverage: a UX criterion without a named test is FAIL"
printf '%s\n' "$AO" | grep -q "^UX-1	found" && printf '%s\n' "$AO" | grep -q "^UX-2	missing" && ok "ac-coverage: reads UX-n from ux.md" || bad "ac-coverage: reads UX-n from ux.md" "$AO"

echo "load-check.sh"
LC() { sh "$S/load-check.sh" "$@"; }
new_repo "$WORK/loadrepo" ""
mkdir -p architectures loadtests
expect_rc 0 "localhost is an allowed target" LC host http://localhost:3000/api
expect_rc 0 "IPv6 loopback is allowed" LC host "http://[::1]:8080/"
expect_rc 3 "other hosts are refused by default" LC host https://api.example.com/v1
printf -- '---\nloadtest_hosts: "localhost .staging.example.test"\ncmd_loadtest: "sh <scenario>"\nloadtest_max_users: 7\n---\n' > architectures/_project.md
expect_rc 0 "a listed domain suffix is allowed" LC host https://api.staging.example.test/x
expect_rc 3 "a lookalike host is refused" LC host https://staging.example.test.evil.io/
# Fake tool: writes generic per-request results and echoes the cap it was given
cat > loadtests/fake.sh <<'SH'
echo "max=$FT_MAX_USERS shape=$FT_SHAPE"
printf 'timestamp,latency_ms,ok,label,status,users\n1700000000000,10,1,GET /x,200,1\n1700000001000,12,1,GET /x,200,1\n' > "$FT_RESULTS"
SH
expect_rc 3 "run refuses a non-allowed target" LC run loadtests/fake.sh --target https://prod.example.com --shape smoke --out loadtests/r1
expect_rc 0 "run with an allowed target" LC run loadtests/fake.sh --target http://localhost:3000 --shape smoke --out loadtests/r1
grep -q "max=7 shape=smoke" loadtests/r1/run.log && ok "run passes FT_MAX_USERS and FT_SHAPE" || bad "run passes FT_MAX_USERS and FT_SHAPE"
expect_rc 0 "run with --allow-host after user confirmation" LC run loadtests/fake.sh --target https://perf.internal.test --shape smoke --out loadtests/r2 --allow-host
grep -q "confirmed by user" loadtests/r2/run.env && ok "confirmed host recorded in run.env" || bad "confirmed host recorded in run.env"
printf 'exit 0\n' > loadtests/noresults.sh
expect_rc 2 "a run without results is NOT-RUN" LC run loadtests/noresults.sh --target http://localhost --shape smoke --out loadtests/r3
# Step load: 10..160 users, throughput flat at 50 rps from 80 users, errors at 160, then back to 10
awk 'BEGIN { print "timestamp,latency_ms,ok,label,status,users"
  split("10 20 40 80 160 160 10 10", U, " "); split("10 20 40 50 50 50 10 10", R, " ")
  split("20 20 21 60 300 320 22 21", Lt, " "); split("0 0 0 0 3 4 0 0", E, " ")
  for (w = 1; w <= 8; w++) { c = R[w] * 10
    for (i = 0; i < c; i++) { ok = (i % 100 < E[w]) ? 0 : 1
      printf "%d,%.1f,%d,%s,%d,%d\n", 1700000000000 + (w - 1) * 10000 + int(i * 10000 / c), Lt[w] * (0.8 + 0.04 * (i % 10)), ok, (i % 3 ? "PATCH /users/:id" : "GET /users"), ok ? 200 : 503, U[w] } } }' > step.csv
LA=$(LC analyze step.csv --window 10); rc=$?
expect_eq "2" "$rc" "no targets: behaviour only, NOT-EVALUATED"
printf '%s\n' "$LA" | grep -q "^knee=p95 rose to .* users=80" && ok "knee found at 80 users" || bad "knee found at 80 users" "$(printf '%s\n' "$LA" | grep knee)"
printf '%s\n' "$LA" | grep -q "^saturation=throughput stopped growing at ~50.0 rps (80 users)" && ok "saturation found" || bad "saturation found"
printf '%s\n' "$LA" | grep -q "^recovery=recovered" && ok "recovery after the load drops" || bad "recovery after the load drops"
printf '%s\n' "$LA" | grep -q "^requests=2400" && ok "all requests counted" || bad "all requests counted"
expect_rc 0 "targets met up to the expected rate: PASS" LC analyze step.csv --window 10 --p95 200 --errors 1 --rps 40
expect_rc 1 "targets not met at the expected rate: FAIL" LC analyze step.csv --window 10 --p95 200 --errors 1 --rps 60
LC analyze step.csv --window 10 --p95 200 --rps 60 | grep -q "^capacity_within_targets=50.0 rps" && ok "capacity within targets reported" || bad "capacity within targets reported"
# Not recovered: latency stays high after the load drops
sed 's/^\(17000000[67][0-9]*\),[0-9.]*,/\1,500,/' step.csv > stuck.csv
LC analyze stuck.csv --window 10 | grep -q "^recovery=NOT recovered" && ok "no recovery detected" || bad "no recovery detected"
# Tool formats
printf 'metric_name,timestamp,metric_value,check,error,error_code,expected_response,group,method,name,proto,scenario,service,status,subproto,tls_version,url,extra_tags\nvus,1700000000,5,,,,,,,,,,,,,,,\nhttp_req_duration,1700000000,12.5,,,,true,,GET,http://h/x,,,,200,,,http://h/x,\nhttp_req_failed,1700000000,0,,,,true,,GET,http://h/x,,,,200,,,http://h/x,\nhttp_req_duration,1700000001,40,,,,false,,GET,http://h/x,,,,500,,,http://h/x,\n' > k6.csv
LC analyze k6.csv --errors 10 | grep -q "^requests=2" && ok "k6 CSV read (only http_req_duration rows)" || bad "k6 CSV read"
expect_rc 1 "k6 failed request counted as an error" LC analyze k6.csv --errors 10
printf 'timeStamp,elapsed,label,responseCode,success,allThreads\n1700000000000,15,"Get, user",200,true,3\n1700000000500,25,"Get, user",503,false,3\n' > jm.jtl
LC analyze jm.jtl | grep -q "^Get, user	2	" && ok "JMeter JTL read, quoted label kept" || bad "JMeter JTL read"
printf '1700000000000000000,200,15000000,0,10,,,,1,GET,http://h/a,\n1700000000500000000,0,30000000,0,0,timeout,,,2,GET,http://h/a,\n' > veg.csv
LC analyze veg.csv | grep -q "^error_pct=50.00" && ok "vegeta CSV read (timeout is an error)" || bad "vegeta CSV read"
printf 'a,b\n1,2\n' > junk.csv
expect_rc 64 "unknown results format is a usage error" LC analyze junk.csv
expect_rc 64 "missing results file is a usage error" LC analyze nope.csv

echo "any stack: coverage formats and test files"
COV() { sh "$S/changed-coverage.sh" "$@"; }
new_repo "$WORK/polyglot" ""
git switch -qc feature/polyglot-coverage-check
mkdir -p src/main/java/com/acme app
printf 'l1\nl2\nl3\n' > src/main/java/com/acme/Foo.java
printf 'p1\np2\np3\n' > app/svc.py
git add . && git commit -qm "code"
# JaCoCo XML, minified on one line; package path + source file name, no src/main/java prefix
printf '<?xml version="1.0"?><report name="x"><package name="com/acme"><class name="com/acme/Foo"><method name="m" desc="()V" line="1"><counter type="LINE" missed="0" covered="1"/></method></class><sourcefile name="Foo.java"><line nr="1" mi="0" ci="3" mb="0" cb="0"/><line nr="2" mi="2" ci="0" mb="0" cb="0"/><line nr="3" mi="0" ci="1" mb="0" cb="0"/></sourcefile></package></report>' > jacoco.xml
expect_rc 0 "JaCoCo XML is read (2/3 lines, gate 50)" COV --lcov jacoco.xml --gate 50
COV --lcov jacoco.xml --gate 50 | grep -q "^src/main/java/com/acme/Foo.java.2.3" && ok "JaCoCo path matched to src/main/java" || bad "JaCoCo path matched to src/main/java"
# Cobertura XML, one element per line
printf '<?xml version="1.0" ?>\n<coverage line-rate="0.5">\n<sources><source>/ci/repo</source></sources>\n<packages><package name="app"><classes>\n<class name="svc.py" filename="app/svc.py">\n<lines>\n<line number="1" hits="1"/>\n<line number="2" hits="0"/>\n<line number="3" hits="4"/>\n</lines></class></classes></package></packages>\n</coverage>\n' > coverage.xml
expect_rc 1 "Cobertura XML is read (2/3 lines, gate 90 FAIL)" COV --lcov coverage.xml --gate 90
COV --lcov coverage.xml --gate 90 | grep -q "^pct=66.7" && ok "Cobertura percentage" || bad "Cobertura percentage"
printf '<report><nothing/></report>\n' > empty.xml
expect_rc 2 "XML without per-line data is NOT-EVALUATED" COV --lcov empty.xml
# AC labels in several stacks' test files; a tag in non-test code doesn't count
mkdir -p src/test/java/x MyApp.Tests tests app2
printf '@DisplayName("AC-1: ok")\n' > src/test/java/x/FooTest.java
printf '[Fact(DisplayName = "AC-2: ok")]\n' > MyApp.Tests/BarTests.cs
printf 'def test_x():\n    """AC-3: ok"""\n' > tests/test_x.py
printf 't.Run("AC-4: ok", func(t *testing.T) {})\n' > app2/handler_test.go
printf '// AC-5: not a test\n' > app2/main.go
printf 'AC-1 AC-2 AC-3 AC-4 AC-5\n' > spec.md
AC_OUT=$(sh "$S/ac-coverage.sh" spec.md)
expect_eq "4" "$(printf '%s\n' "$AC_OUT" | sed -n 's/^found=//p')" "AC labels found in JUnit, xUnit, pytest and Go test files"
expect_eq "AC-5" "$(printf '%s\n' "$AC_OUT" | sed -n 's/^missing=//p')" "a tag in non-test code is not a test"

printf '\n%s passed, %s failed\n' "$pass" "$fail"
[ "$fail" = 0 ]
