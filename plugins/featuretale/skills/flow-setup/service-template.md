---
# featuretale service context. A map of this service for people and agents: what it is
# for, what it exposes, what it depends on, what data it owns. Facts with evidence only.
featuretale_version: {{version}}
updated: {{date}}
service: {{service name}}
---

# Service context: {{service name}}

> Written by `/flow-setup` from the code, then kept current by each feature, small change
> and bug fix in its own branch. Every row cites its evidence (`file:line`). When the code
> and this file disagree, the code wins: fix the row. Keep it under ~150 lines. Never put
> secrets or config values here, only names.

**Responsible for:** {{one or two lines: the business capability this service owns}}

**Not responsible for:** {{what neighbours own, e.g. "authentication and tokens (auth-service)"}}

## Exposes

APIs, events and jobs other parts of the system use. One row per item, sorted by name.

| Interface | Kind | Consumers (known) | Evidence |
| --- | --- | --- | --- |
| {{PATCH /users/:id/status}} | {{HTTP / gRPC / event / webhook / cron / CLI}} | {{web app, admin panel / unknown}} | {{src/user/user.controller.ts:42}} |

## Depends on

Everything this service calls or listens to. One row per dependency, sorted by name.

| Dependency | Internal / external | Sync / async | Protocol | Purpose | Timeout · retry | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| {{auth-service}} | {{internal}} | {{sync}} | {{HTTP}} | {{validate access tokens}} | {{2 s · none / not set}} | {{src/common/auth.client.ts:8}} |

## Owns data

Stores this service owns. Data it reads from another service's store is a dependency above.

| Store | Tables / collections / keys | Notes (retention, TTL, soft delete, tenancy) | Evidence |
| --- | --- | --- | --- |
| {{PostgreSQL users_db}} | {{users, privacy_settings}} | {{soft delete via deleted_at}} | {{migrations/}} |

## Runtime

- Entry points: {{e.g. HTTP server src/main.ts; Kafka consumer src/consumers/; cron src/jobs/}}
- Configuration: {{env var NAMES only, e.g. DATABASE_URL, AUTH_SERVICE_URL}} ({{file}})
- Deployment: {{e.g. Docker image, k8s deployment in deploy/; unknown}}

## Open questions

- {{what the code can't show, e.g. "Who else consumes user.deactivated? (not visible from this repo)"}}
