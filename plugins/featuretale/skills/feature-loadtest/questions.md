# Load test question bank

★ = required. Skip what the HLD, BRD, plan or `_project.md` already answer, and say where
the answer came from.

## Round 1: where and how much

1. ★ **Target:** Which environment and base URL? (local, docker compose, a staging or
   performance environment). Confirm it is not production. A shared environment: who else
   uses it, and is it OK to load it now?
2. ★ **Expected load:** Peak concurrent users or requests per second for this feature, today
   and in 12 months? (Suggest from HLD §7 "Scale" and BRD KPIs, e.g. "HLD says 2,000 DAU;
   assume a peak of ~50 rps".)
3. ★ **Targets:** p95 and p99 latency, acceptable error rate, and the throughput it must hold
   (from HLD §7; ask only for what's missing). "No targets, just show me the behaviour" is a
   valid answer.
4. **Shape:** step (default: the load curve and recovery), spike, or soak? How long can the
   run take?

## Round 2: what to send

5. ★ **Journeys:** Which user flows, and in what mix? (Suggest from the BRD stories and the
   LLD APIs, e.g. "70% GET list, 25% PATCH status, 5% POST".)
6. ★ **Data and auth:** How is test data seeded, and how do test users log in (token pool,
   test accounts, auth stub)? How is it cleaned up?
7. ★ **External dependencies:** For each external call in HLD §3a: stub, mock or sandbox?
   (Never the real third-party API under load.)

## Round 3: what to watch

8. **Server-side signals:** How can we see CPU, memory, DB connections, queue lag and error
   logs during the run? (A read-only command for `cmd_load_monitor`, or the user's dashboards.)
9. **Comparison:** Compare with the base branch or an earlier run? (Needs the same
   environment and data.)
