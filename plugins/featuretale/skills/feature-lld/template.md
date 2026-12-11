---
doc: lld
feature: {{slug}}
owner: "{{developer}}"
reviewer: "{{tech lead}}"
status: draft            # mirrors tracker.md; tracker.md is the source of truth
brd: ./brd.md
hld: ./hld.md
---

# LLD: {{Feature title}}

## 0. Architecture notes (only if the HLD was skipped; delete otherwise)

> HLD skipped by {{name}}: {{reason}}. These notes stand in for it.

- **Components touched:** {{modules / services}}
- **Data flow:** {{request → service → store → events}}
- **Integrations:** {{external APIs, queues, other services, or none}}
- **Security:** {{auth, PII, permissions decisions}}
- **Observability:** {{logs / metrics / alerts, or none}}

## 1. Summary

{{What changes at code level, in two or three sentences.}}

## 2. File-level change list

| # | File | Change | Why (HLD §) |
| --- | --- | --- | --- |
| 1 | `{{src/calls/call.service.ts}}` | {{new / modify / delete}} | {{HLD §3}} |

## 2a. Reuse and dependencies

> Conventions §13. Reuse first; new shared code only where two or more modules need it.

| Kind | Reuse (existing, with path) | Add (new, with path) |
| --- | --- | --- |
| Constants / enums | {{`UserStatus` in src/common/constants/user.ts}} | {{`REFUND_REASONS` in src/common/constants/refund.ts}} |
| Helpers | {{`formatMoney()` in src/common/utils/money.ts}} | {{none}} |
| Services | {{`NotificationService.send()`}} | {{none}} |
| Shared modules | {{src/common}} | {{none / module and why}} |

**Import direction:** {{e.g. refunds → payments → common; nothing imports refunds}}.
Cycle risks and how they're avoided: {{none / extract X into common}}.

**Design patterns:** {{none beyond the repo's existing ones / adapter for the provider
API, because ...}}

## 2b. Domain models and interfaces

### Models

| Model | Kind | Fields (type) | Rules that must always hold | Owner module |
| --- | --- | --- | --- | --- |
| {{Refund}} | {{entity}} | {{id, orderId, amount (Money), status (RefundStatus), createdAt}} | {{amount > 0 and ≤ order total; status moves only as in §5}} | {{refunds}} |
| {{Money}} | {{value object}} | {{amount, currency}} | {{non-negative; currency ISO 4217}} | {{common}} |

### Data crossing a boundary (requests, responses, events, DTOs)

| Name | Direction | Fields | Versioning |
| --- | --- | --- | --- |
| {{CreateRefundRequest}} | {{in, HTTP}} | {{orderId, amount, reason}} | {{v1; new fields optional}} |
| {{refund.created}} | {{out, event}} | {{refundId, orderId, amount, at}} | {{schema v1; consumers ignore unknown fields}} |

### Interfaces between modules

| Interface | Methods (in → out, errors) | Implemented by | Called by | Lives in |
| --- | --- | --- | --- | --- |
| {{PaymentGateway}} | {{refund(orderId, Money) → RefundResult; ProviderUnavailable}} | {{StripeGateway (payments)}} | {{RefundService (refunds)}} | {{common/payments}} |

## 3. API specs

### 3.1 {{METHOD /path}} (or event `{{name}}`)

- **Auth:** {{...}}
- **Request:**

```json
{ }
```

- **Response 200:**

```json
{ }
```

- **Errors:** see §7.

## 4. Data model and migrations

### 4.0 Access patterns (design the schema from these)

| # | Query or write | Frequency | Index / key that serves it |
| --- | --- | --- | --- |
| Q1 | {{refunds for an order}} | {{per request, ~50/s peak}} | {{idx (order_id)}} |
| Q2 | {{a user's refunds, newest first}} | {{~5/s}} | {{idx (user_id, created_at desc)}} |
| W1 | {{insert refund}} | {{~5k/day}} | {{PK}} |

**Volume and growth:** {{~2M rows/year}}. **Retention:** {{7 years, archive after 2}}.
**At 10×:** {{partition by month on created_at; Q1/Q2 still hit one partition}}.

### 4.1 {{table / collection}}

| Field | Type | Null | Default | Index | Notes |
| --- | --- | --- | --- | --- | --- |
| {{id}} | {{uuid}} | no | | PK | |
| {{created_at / updated_at / created_by}} | {{timestamp / id}} | no | {{now}} | | {{audit fields as in the repo's other tables}} |

- **Migration up:** {{...}}
- **Migration down (rollback):** {{...}}
- **Backfill:** {{none / plan}}
- **Compatibility:** {{new columns optional; old code keeps working; removals of old
  fields are a later release, listed here}}

## 5. States and transitions

```mermaid
stateDiagram-v2
  [*] --> {{ringing}}
  {{ringing}} --> {{connected}}: {{accept}}
```

| From | Event | To | Side effects |
| --- | --- | --- | --- |
| {{ringing}} | {{accept}} | {{connected}} | {{...}} |

## 6. Sequence diagrams

### 6.1 {{main flow}}

```mermaid
sequenceDiagram
  participant A as {{Client}}
  participant B as {{Service}}
  A->>B: {{request}}
```

## 6a. Internal call graph

### {{main flow, e.g. create refund}}

```mermaid
flowchart LR
  %% module/class/function level, down to stores and outbound connections (HLD §3a)
  ctl[{{RefundController.create}}] --> svc[{{RefundService.create}}]
  svc --> repo[({{RefundRepository → refunds table}})]
  svc --> gw[{{PaymentGateway.refund}}]
  svc -.-> evt[[{{publish refund.created}}]]
```

Allowed direction: {{controller → service → repository / gateway interface; nothing in
common imports refunds}}.

## 7. Error matrix

| Case | Detected where | Code / status | Client sees | Retry? |
| --- | --- | --- | --- | --- |
| {{callee offline}} | {{service}} | {{409 CALLEE_OFFLINE}} | {{message}} | {{no}} |

## 8. Concurrency, idempotency, retries and timeouts

- {{race condition and how it is prevented}}
- {{idempotency key / dedupe strategy}}
- {{timeouts and retry policy}}

## 9. Config and feature flags

| Name | Type | Default (dev / staging / prod) | Purpose |
| --- | --- | --- | --- |
| {{FEATURE_X_ENABLED}} | bool | {{true / true / false}} | {{kill switch}} |

## 10. Impact map

| Existing item | Kind | Callers / consumers | Existing tests | Risk | Action |
| --- | --- | --- | --- | --- | --- |
| `{{UserService.getProfile}}` | {{function / API / table / event / shared component}} | {{files or services}} | {{test files, or "none"}} | {{high / medium / low}} | {{characterisation test first / run tests / none}} |

## 11. Test plan

| Level | Scope | Files | Tool |
| --- | --- | --- | --- |
| Unit | {{...}} | {{...}} | {{the repo's unit test runner}} |
| Integration | {{...}} | {{...}} | {{the repo's integration setup}} |
| E2E | {{...}} | {{...}} | {{...}} |

Coverage target: {{from _project.md, default ≥ 90% of changed lines}}.

## 12. BRD acceptance criteria → tests

Level for every AC test: **{{ac_test_level from _project.md: e2e / integration / unit-mocked}}**.

| AC | Test name | Level | File |
| --- | --- | --- | --- |
| AC-1 | `AC-1: {{short description}}` | {{ac_test_level}} | `{{path}}` |

## 13. Assumptions

- {{assumption}}

## 14. Open questions

| # | Question | For | Status |
| --- | --- | --- | --- |
| Q1 | {{question}} | {{name}} | open |

## 15. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{suggestion}} | {{risk / performance / quality / ...}} | {{S/M/L}} | pending |
