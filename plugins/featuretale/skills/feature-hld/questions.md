# HLD question bank

★ = required. Others may be answered "skip". Pre-fill suggested answers from the BRD and
the repo scan. Never ask what `brd.md` or the code already answers.

## Round 1: shape

1. ★ **Services and modules:** Which existing services or modules does this touch? Do we
   need new ones? (Suggest the list you found in the repo.)
2. ★ **Non-functional targets:** Scale (e.g. concurrent users/calls, requests per second),
   latency (p95), availability, data retention?
3. ★ **Security and privacy:** Authentication and authorisation, encryption in transit and
   at rest, PII handled, audit needs?
4. **Third parties and infrastructure:** Which third-party services or infrastructure are
   needed (e.g. TURN/SFU provider, push notifications, payment gateway)? Is a vendor
   already chosen?

## Round 2: data and operations

5. **Data stores:** Which data stores, and does this need a migration or backfill?
6. **Compatibility and rollout:** What backward-compatibility, rollout and rollback plan do
   we need (old clients, API versions, feature flags)?
7. **Observability:** Which metrics, logs, alerts and dashboards are needed?

## Round 3 (only if needed)

- Resolve any BRD story that has no component yet.
- Confirm the Assumptions list.
