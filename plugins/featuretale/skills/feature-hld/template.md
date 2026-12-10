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

## 6. Data stores and migrations

| Store | Change | Migration / backfill |
| --- | --- | --- |
| {{e.g. Postgres calls table}} | {{new table}} | {{none / backfill plan}} |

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
