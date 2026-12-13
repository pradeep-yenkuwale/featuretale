---
doc: mini-spec
change: {{slug}}
branch: feature/{{slug}}
owner: "{{owner}}"
requested_by: "{{name}}"
ticket: "{{ticket}}"
status: draft            # draft | approved | built | review-go | review-no-go | done
approved_by: ""
self_approved: false
date: {{date}}
---

# Small change: {{title}}

## Problem

{{What is asked and why, in two or three sentences.}}

## Acceptance criteria

- **AC-1:** Given {{context}}, when {{action}}, then {{result}}.

## Out of scope

- {{item}}

## Contract

> API, message or data change. Write `n/a — <why>` if there is none.

| Item | Value |
| --- | --- |
| Method and path | `{{PATCH /users/:id/status}}` |
| Auth | {{guard / role / "own record only"}} |
| Request | `{{ { "active": boolean } }}` |
| Success | {{200 + body / 204}} |
| Errors | {{400 invalid body · 403 not allowed · 404 unknown id · ...}} in the service's error format |
| Data change | {{field / migration (with rollback) / none}} |

## UI

> Screens, states and copy this change touches (conventions §17). `n/a — <why>` if none.

| Screen | States | Copy (exact) | Components reused | Mockup |
| --- | --- | --- | --- | --- |
| {{Profile settings}} | {{default, saving, error}} | {{"Deactivate account" / "Couldn't save. Try again."}} | {{Switch, Toast (src/ui)}} | {{ux/sc1-settings.html or n/a}} |

UX criteria (tested like ACs, named `UX-n: ...`):

- **UX-1:** {{the switch is disabled while saving and shows the error with a retry}}

## Concerns

> Every row gets a decision or `n/a — <why>`. Decisions that change behaviour have an AC.

| Concern | Decision | AC |
| --- | --- | --- |
| Authorization | {{who may call; what others get}} | {{AC-n}} |
| Validation | {{rejected inputs}} | {{AC-n}} |
| Idempotency / no-op | {{same value again → 200 / 204 / 409}} | {{AC-n}} |
| Side effects | {{sessions, caches, events, notifications, or none}} | {{AC-n}} |
| Audit | {{who/when/what recorded where, or n/a — why}} | |
| Observability | {{log line / metric, or n/a — why}} | |
| Compatibility | {{existing readers and clients unaffected because ...}} | |

## Impact map

| Existing item | Callers / consumers | Existing tests | Risk |
| --- | --- | --- | --- |
| `{{item}}` | {{files}} | {{tests or "none"}} | {{high / medium / low}} |

**Reuse:** {{constants, helpers, services to reuse (paths); new shared code and where; none}}

## Tasks

- [ ] **T1:** {{title}}
  - Tests first: `AC-1: {{...}}` in `{{path}}`
  - Files: `{{path}}`
  - Verify: `{{command}}`
  - Commit: {{sha once done}}

## Assumptions

- {{assumption}}

## AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{suggestion}} | {{type}} | {{S/M/L}} | pending |

## Log

- {{date}} created by {{owner}}
