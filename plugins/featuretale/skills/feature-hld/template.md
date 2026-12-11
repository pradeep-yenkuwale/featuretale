---
doc: hld
feature: {{slug}}
owner: "{{tech lead}}"
status: draft            # mirrors tracker.md; tracker.md is the source of truth
brd: ./brd.md
---

# HLD: {{Feature title}}

## 1. Summary

{{Two or three sentences: what we are building and the shape of the solution.}}

## 2. Context

```mermaid
flowchart LR
  user([{{Persona}}]) --> app[{{Client app}}]
  app --> svc[{{Existing service}}]
  svc --> new[{{New component}}]:::new
  classDef new stroke-dasharray: 5 5
```

## 3. Components

| Component | New / changed / reused | Responsibility | Owner team |
| --- | --- | --- | --- |
| {{name}} | {{new}} | {{responsibility}} | {{team}} |

```mermaid
flowchart TB
  %% component diagram: internal parts and their dependencies
```

## 3a. Service interaction map

> Every connection the feature adds, changes or relies on. Found in the code first,
> confirmed in the interview.

| # | From → To | Internal / external | Sync / async | Protocol | Purpose | Volume (per request / per day) | Timeout · retry | If it fails | New / changed / existing |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| C1 | {{app → refunds-svc}} | {{internal}} | {{sync}} | {{HTTP}} | {{create refund}} | {{1 / 5k}} | {{2 s · none}} | {{show error, user retries}} | {{new}} |
| C2 | {{refunds-svc → payment provider}} | {{external}} | {{sync}} | {{HTTPS SDK}} | {{issue refund}} | {{1 / 5k}} | {{5 s · 2× backoff}} | {{mark pending, retry job}} | {{new}} |
| C3 | {{refunds-svc → billing-svc}} | {{internal}} | {{async}} | {{event refund.created}} | {{update invoice}} | {{1 / 5k}} | {{n/a · at-least-once}} | {{dead-letter queue + alert}} | {{new}} |

**Summary:** {{4}} services involved, {{1}} external dependency, {{3}} new connections,
longest synchronous chain {{2}} hops ({{app → refunds-svc → provider}}).

**Flags:** {{none / sync chain > 3 hops / new external dependency on the request path /
fan-out to N services / shared database between X and Y / cycle X ↔ Y / call without
timeout}}, each with the decision taken.

```mermaid
flowchart LR
  %% one edge per row above; dashed = async, label = protocol
  app[{{App}}] -->|HTTP| svc[{{refunds-svc}}]:::new
  svc -->|HTTPS| ext[({{Payment provider}})]
  svc -.->|refund.created| bill[{{billing-svc}}]
  classDef new stroke-dasharray: 5 5
```

## 4. Data flow

### {{US-1 title}}

```mermaid
sequenceDiagram
  participant U as {{User}}
  participant A as {{App}}
  participant S as {{Service}}
  U->>A: {{action}}
  A->>S: {{call}}
```

## 5. Technology choices (ADRs)

### ADR-1: {{decision title}}

- **Decision:** {{what we chose}}
- **Alternatives considered:** {{option A}}, {{option B}}
- **Why:** {{reasons, trade-offs}}
- **Consequences:** {{what this commits us to}}

## 6. Data ownership and stores

| Data | Owner service | Store | Change | Main access patterns | Volume and growth | Retention | Scales by | Migration / backfill |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| {{refunds}} | {{refunds-svc}} | {{Postgres}} | {{new table}} | {{by order id; by user, newest first; daily report}} | {{5k/day, ~2M/year}} | {{7 years (finance)}} | {{indexes; partition by month after 10M rows}} | {{none}} |

One owner per piece of data: other services read it through the owner's API or events,
not its tables.

## 7. Non-functional requirements

| NFR | Target | How we verify |
| --- | --- | --- |
| Scale | {{number}} | {{load test / estimate}} |
| Latency (p95) | {{number}} | {{metric}} |
| Availability | {{e.g. 99.9%}} | {{SLO}} |
| Data retention | {{period}} | {{job / policy}} |

## 8. Security and privacy

- AuthN/AuthZ: {{...}}
- Encryption: {{in transit / at rest}}
- PII: {{fields, handling}}
- Audit: {{events}}
- STRIDE notes: {{short pass}}

## 9. Rollout, compatibility and rollback

{{feature flag, versioning, old clients, rollback steps}}

## 10. Observability

| Signal | Name | Alert / dashboard |
| --- | --- | --- |
| Metric | {{e.g. call_setup_ms}} | {{alert when p95 > X}} |

## 11. Risks

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| {{risk}} | {{L/M/H}} | {{L/M/H}} | {{mitigation}} |

## 12. BRD traceability

| BRD item | HLD component(s) | Notes |
| --- | --- | --- |
| US-1 / AC-1 | {{component}} | |

## 13. Assumptions

- {{assumption}}

## 14. Open questions

| # | Question | For | Status |
| --- | --- | --- | --- |
| Q1 | {{question}} | {{name}} | open |

## 15. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{suggestion}} | {{simplification / security / ...}} | {{S/M/L}} | pending |
