---
feature: {{slug}}
date: {{YYYY-MM-DD}}
tool: {{k6 / JMeter / vegeta / ...}}
target: {{environment and host (never production)}}
shape: {{smoke + step | spike | soak}}
---

# Load test: {{feature name}}

## Summary

{{3–5 plain sentences: how the system behaves as load grows, how much it handles within the
targets, what slows it down first and why, and whether it recovers. E.g. "Latency stays flat
up to ~120 users (45 rps). Beyond that p95 climbs from 40 ms to 900 ms while throughput stays
at ~50 rps: the DB connection pool (20) is exhausted. When load drops, it recovers within
one window."}}

| | |
| --- | --- |
| Capacity within targets | {{capacity_within_targets}} |
| Peak throughput | {{peak_throughput}} |
| Knee (latency starts to climb) | {{knee}} |
| Saturation (throughput stops growing) | {{saturation}} |
| Recovery after load drops | {{recovery}} |
| Drift over the run | {{drift}} |
| Targets | {{result}}: {{reason}} ({{targets}}) |

## Setup

- **Journeys and mix:** {{e.g. 70% GET /users, 25% PATCH /users/:id/status, 5% POST}}
- **Shape:** {{steps, users per step, hold time, ramp-down}} · peak {{n}} users (cap {{loadtest_max_users}})
- **Data:** {{how seeded, how many rows, cleanup}}
- **External dependencies:** {{each one: stubbed / mocked / sandbox}}
- **Environment:** {{instances, CPU/memory, DB size; how it differs from production}}
- **Scenario:** `loadtests/{{slug}}/{{file}}` · results `loadtests/{{slug}}/results/{{run}}` (not committed)

## Load curve

Copied from `load-check.sh analyze` (`--- timeline`).

| t (s) | Users | rps | p50 ms | p95 ms | p99 ms | Errors % | Meets targets |
| --- | --- | --- | --- | --- | --- | --- | --- |

```mermaid
xychart-beta
  title "p95 latency (ms) as load grows"
  x-axis "users" [{{users per window}}]
  y-axis "p95 ms"
  line [{{p95 per window}}]
```

## Where it slows down and why

| Signal | When (t, users) | Evidence |
| --- | --- | --- |
| {{e.g. DB pool 20/20 in use}} | {{t=240s, 120 users}} | {{monitor.log; pg_stat_activity}} |
| {{e.g. slow query}} | | {{query, table, `file:line`}} |

**Bottleneck:** {{the first resource that ran out, the HLD §3a hop or LLD §4.0 query it maps
to, and why}}

**Hypotheses** (from the design):

| Hypothesis | Result | Evidence |
| --- | --- | --- |
| {{the orders → payments sync hop is the knee}} | {{confirmed / refuted / not reached}} | |

## Endpoints and errors

| Endpoint | Requests | p95 ms | Errors % |
| --- | --- | --- | --- |

| Count | Status | Endpoint | Cause |
| --- | --- | --- | --- |

## Compared with the previous run

{{Only when there is one: same shape, per step before → after (p95, rps, errors), and what changed.}}

## Findings

| # | Severity | Finding | Evidence | Suggested fix | Decision |
| --- | --- | --- | --- | --- | --- |
| 1 | {{Blocker / Major / Minor}} | | | | {{fix task L1 / accepted by <name> / design change}} |

## Assumptions and open questions

- {{e.g. staging has 2 instances, production 6: capacity scaled by instance count is an estimate, not measured}}

## AI suggestions

| # | Suggestion | Why | Decision |
| --- | --- | --- | --- |
| 1 | | | {{accept / reject / later}} |
