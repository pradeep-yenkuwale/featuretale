---
name: feature-loadtest
description: "Optional featuretale stage between build and review: load-test a built feature against a safe target and report how the system behaves under load: latency, throughput and errors as load rises, where latency climbs (knee), where throughput stops growing, whether it recovers, and what the bottleneck is, then check the HLD's performance targets. Writes loadtest.md. Use when the user asks to load test, stress test, spike or soak test, or check performance, capacity or scalability of a feature: 'how many users can this handle?', 'will it hold at peak?'."
argument-hint: "[feature-slug] [smoke|step|spike|soak]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - Bash
---

# /feature-loadtest: behaviour under load (optional stage, after build)

**Run by:** the developer or tech lead, after `/feature-build` and before `/feature-review`.
**Writes:** the scenario in `loadtests/<slug>/`, `architectures/<slug>/loadtest.md`, the
tracker's `loadtest` status, and fix tasks when the test finds problems. Raw results go to
`loadtests/<slug>/results/` and are not committed.

**A load test is not a unit test.** Its job is to show how the system *behaves* as load rises
and falls: how latency, throughput and errors change, where it starts to slow down, where it
stops scaling, what runs out first, and whether it recovers. A pass/fail against targets is
reported, but second, and never instead of the behaviour.

**Optional.** Features without performance targets don't need it. When the HLD (§7) or BRD
sets targets (users, rps, latency) and nobody runs it, the review lists it as NOT-EVALUATED.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 0. Safety rules (always)

A load test generates real traffic. These rules are never relaxed on your own initiative:

1. **Never production.** The target must pass `${CLAUDE_PLUGIN_ROOT}/scripts/load-check.sh host <url>`
   (`loadtest_hosts` in `_project.md`; default: localhost only). For any other host, ask the
   user to confirm that it is not production and that they own it, then pass `--allow-host`
   and log it: `tracker.sh log <slug> "loadtest target <host> confirmed by <name>"`.
2. **Never load a third party.** Every external dependency in the HLD's service interaction
   map (§3a) and in `architectures/_service.md` (*Depends on*, external) is stubbed, mocked, or pointed at its sandbox within its published rate limits.
   List how each one is handled before the first run. If one can't be isolated, stop and ask.
3. **Capped.** The scenario reads `FT_MAX_USERS` (`loadtest_max_users`, default 50) and
   never goes above it. Going higher needs the user's yes and a profile change.
4. **Smoke first.** Every session starts with a `smoke` run (1–2 users, about a minute). The
   real shape runs only after the smoke run is clean.
5. **Synthetic data.** Seed test data in the test environment; no real user data or PII.
   Say how the data is cleaned up (or that the environment is disposable).
6. **Ask before each run.** Show target, shape, peak users and duration; run on a yes.
7. **Stop early** when errors stay above 50% or the environment looks unhealthy (monitor
   output, crash loops). Where the tool supports it, the scenario aborts on its own.

## 1. Load context and gate

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it (§14 for load tests).
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop). Run `profile-check.sh`.
3. Resolve the slug and be on `feature/<slug>`; `check-branch.sh --git-state` before writing.
4. Gate: `execution` must be `done` (tracker.sh enforces it). Then the `loadtest` status:
   - `not_started` / `changes_requested` (fix tasks done) → start (step 2).
   - `in_progress` → an interrupted run: read `loadtests/<slug>/` and `results/`, continue.
   - `stale` → the log says which task changed code after sign-off. Offer **re-run**
     (recommended) or **re-confirm without a run** with a reason:
     `tracker.sh log <slug> "loadtest re-confirmed without a re-run by <name>: <why>"`, then
     `tracker.sh set <slug> loadtest approved --by "<name>"`.
   - `approved` → show the summary from `loadtest.md`; ask whether to run again.
   - `skipped` → it was skipped on purpose; ask whether to run it now.
5. **Tool.** `cmd_loadtest` in `_project.md`. If empty: look for an existing setup (k6
   scripts, `*.jmx`, `locustfile.py`, Gatling simulations, vegeta targets, Artillery yaml)
   and propose a command; with no setup, suggest **k6** (writes one row per request). The
   tool must write per-request results that `load-check.sh analyze` reads: k6
   `--out csv=<results>`, JMeter `-l <results>`, vegeta `encode --to csv`, or the generic
   CSV (`timestamp,latency_ms,ok,label,status,users`), e.g. from a Locust or Gatling hook. Never
   install a tool without a yes. Write the keys to `_project.md` (cmd_loadtest, and
   loadtest_hosts or cmd_load_monitor if the user gave them) and say so.
6. `tracker.sh set <slug> loadtest in_progress` once the user has agreed to run it.

**Small change or bug fix.** The same steps work without a tracker stage: write `loadtest.md`
next to the mini-spec or bugfix record, and note the result in its Log.

## 2. Read what the design says

From the docs, not from memory:

- **Targets:** HLD §7 (scale, p95, availability), BRD KPIs and ACs. Turn them into numbers:
  expected peak users or rps, p95/p99 latency, error rate. Missing → ask (step 3).
- **What to watch:** HLD §3a (the longest synchronous chain, fan-out, external calls and
  their timeouts, shared stores), §6 data ownership; LLD §4.0 access patterns (queries on
  growing tables), §2b interfaces and §6a call graph; the plan's impact map.
- Write 2–4 **hypotheses** to confirm or refute, e.g. "the knee comes from the
  `orders → payments` synchronous hop (timeout 2 s)", "`GET /users?status=` without an index
  slows down as the table grows".

## 3. Interview

Ask the questions in `${CLAUDE_SKILL_DIR}/questions.md` that the docs don't already answer
(★ = required): target environment and URL, expected load, targets, user journeys and their
mix, test data and auth, external dependencies, what to monitor, shape and duration.

## 4. Design the scenario

1. **Journeys:** the real mix of user flows (e.g. 70% read, 25% update, 5% create), with
   think time, varied data (not one id that's always cached), and a pool of test users or
   tokens. Every request has a short label (method + route template).
2. **Shapes** (`FT_SHAPE`), scaled from the expected peak and capped at `FT_MAX_USERS`:

   | Shape | Load | Shows |
   | --- | --- | --- |
   | `smoke` | 1–2 users, ~1 min | the script works; errors near 0 |
   | `step` (default) | steps of 10%, 25%, 50%, 100%, 150%, 200% of the expected peak, 1–3 min each, then down to 10% for 2 min | the load curve, knee, saturation, recovery |
   | `spike` | low, a sudden jump to several times the peak for 1–2 min, then low | survival of a burst, recovery time |
   | `soak` | the expected peak for 30–120 min | drift: leaks, growing queues, slow degradation |

3. Write it to `loadtests/<slug>/` in the tool's format, reading `FT_TARGET`, `FT_SHAPE`
   and `FT_MAX_USERS`, plus a short `loadtests/<slug>/README.md` (how to run it, stubs, data
   setup). Reuse existing load-test helpers in the repo.
4. **Server side:** what to sample while it runs: CPU, memory, DB connections and pool use,
   slow queries, queue depth or consumer lag, GC, restarts, error-log rate. Put a read-only
   command in `cmd_load_monitor` (e.g. `docker stats --no-stream`, `kubectl top pods`, a
   metrics endpoint, a DB connections query). Without it, ask the user to watch their
   dashboards and share what they saw at the knee.
5. Show the plan (journeys, shapes, peak, duration, stubs, target) and run on a yes.

## 5. Run and analyse

1. **Smoke:** `${CLAUDE_PLUGIN_ROOT}/scripts/load-check.sh run loadtests/<slug>/<file> --target <url> --shape smoke --out loadtests/<slug>/results/<date>-smoke`,
   then `load-check.sh analyze <results>`. Every journey must appear in the endpoints list
   with errors near 0. If not, fix the scenario or the setup, not the application.
2. **Main run** (the shape agreed, `step` by default), with the same `run` command.
   `status=REFUSED` → safety rule 1. `status=NOT-RUN` → fix the command; never make up results.
3. **Analyse:** `load-check.sh analyze <results> --p95 <ms> --p99 <ms> --errors <pct> --rps <expected>`
   with the targets from step 2 (leave out the ones that don't exist). Copy its keys and
   tables exactly: `knee`, `saturation`, `recovery`, `drift`, `peak_throughput`,
   `capacity_within_targets`, `result`. **Never estimate a number** that the script didn't
   produce.
4. **Correlate:** at the knee and saturation timestamps (`t_s` from the start in `run.env`),
   read `monitor.log`, the application logs and slow-query logs. Name what ran out first,
   with evidence, e.g. "DB pool at 20/20 from t=240 s, the same window as the knee".
5. **Check the hypotheses** from step 2: confirmed, refuted, or not reached.
6. **Compare** with the previous `loadtest.md`, if any (before/after table per step).

## 6. Write loadtest.md

Fill `architectures/_templates/loadtest.md` or `${CLAUDE_SKILL_DIR}/template.md`. The
**behaviour comes first**: a plain-language summary (how it behaves as load grows, capacity,
first bottleneck, recovery), the load curve table and chart, knee, saturation, recovery,
drift, slowest endpoints, errors, server-side signals and the bottleneck analysis with
`file:line` or the query and the HLD §3a hop. Then the targets result as the script gave it,
written as "Targets: PASS (within targets up to 180 rps)", never as a bare PASS.

**Findings,** each with evidence and a suggested fix:

- **Blocker:** targets missed at the expected load; no recovery after the load drops;
  wrong or lost data under concurrency; failure spreading to other services (§3a).
- **Major:** the knee is below 1.5× the expected peak (little headroom); error bursts;
  timeouts or retries missing or wrong; an unindexed query on a growing table; a resource
  that grows in a soak run.
- **Minor:** tuning (pool sizes, cache TTLs), observability gaps found during the run.

End with AI suggestions (3–5: capacity, caching, async, limits, alerts; accept / reject /
later).

## 7. Decide with the user

Show the summary and the top findings, then ask:

- **Sign off:** the behaviour is acceptable. Findings left open are accepted by name:
  `tracker.sh log <slug> "loadtest finding accepted by <name>: <finding>"`, then
  `tracker.sh set <slug> loadtest approved --by "<name>"` (`--self` if it's the person
  running the flow).
- **Fix first:** one task per finding the user picks, added to `plan.md` under **Load test
  fix tasks** (ids `L1`, `L2`, ... test-first like every task), `tracker.sh task <slug> L<n> todo --title "<title>"`,
  then `tracker.sh set <slug> loadtest changes_requested --by "<name>"` (the feature goes
  back to execution). Next: `/feature-build <slug>`, then `/feature-loadtest <slug>` again.
- **Design change:** the fix needs a cache, a queue, async processing, partitioning or a new
  index strategy the design doesn't have → `/feature-change <slug>` on the HLD or LLD.
- **Skip:** `tracker.sh set <slug> loadtest skipped --by "<name>" --reason "<why>"`.

Then `tracker.sh validate <slug>`. Ask before adding `loadtests/*/results/` to `.gitignore`.
Commit `loadtest.md`, the scenario, `plan.md` and the tracker as
`docs(<slug>): load test <one-line behaviour summary>`. Next: `/feature-review <slug>` (or
`/feature-build <slug>` for fix tasks).
