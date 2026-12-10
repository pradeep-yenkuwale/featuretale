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

### 4.1 {{table / collection}}

| Field | Type | Null | Default | Index | Notes |
| --- | --- | --- | --- | --- | --- |
| {{id}} | {{uuid}} | no | | PK | |

- **Migration up:** {{...}}
- **Migration down (rollback):** {{...}}
- **Backfill:** {{none / plan}}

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
| Unit | {{...}} | {{...}} | {{jest}} |
| Integration | {{...}} | {{...}} | {{supertest}} |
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
