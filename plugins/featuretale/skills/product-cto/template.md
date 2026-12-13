---
# featuretale CTO review. Written by /product-cto; status via product.sh only.
featuretale_version: {{version}}
product: {{product-slug}}
reviewer: {{CTO or technical lead name}}
status: draft
updated: {{date}}
---

# {{Product name}}: CTO review

> A technical challenge pass on `product-design.md`. This review proposes; the founder
> decides in `/product-design`. Claims are tagged **[cto]** (the reviewer said it),
> **[research]** (checked, with a link) or **[assumption]**.

## 1. Verdict

**{{Feasible / Feasible with changes / Not feasible as designed}}** for the MVP with the
team, budget and timeline in product.md.

- **Top risks:** {{1–3 lines, each pointing to a challenge below}}
- **Must change before building:** {{the blockers, or "none"}}

## 2. Technical context

| Topic | Answer | Evidence |
| --- | --- | --- |
| Team and skills | {{2 full-stack developers, strong in TypeScript}} | {{cto}} |
| Preferred or required stack | {{...}} | {{...}} |
| Hosting and budget for running costs | {{...}} | {{...}} |
| Existing systems to integrate | {{...}} | {{...}} |
| Security, privacy and compliance duties | {{...}} | {{...}} |

## 3. Technical challenges

Severity: **blocker** (can't build the design as it is), **major** (costly or risky,
needs a decision), **minor** (worth knowing).

| ID | Challenge | Features | Severity | Why it is hard | Suggested approach |
| --- | --- | --- | --- | --- | --- |
| T1 | {{real-time slot availability across 3 booking channels}} | {{F1, F3}} | {{major}} | {{double bookings under concurrency}} | {{single source of truth with slot holds that expire}} |

## 4. Architecture direction

A direction for the first release, not an HLD: each feature's HLD decides the details.

- **Shape:** {{modular monolith / a few services / serverless}}, because {{team size,
  release speed, scaling needs}}.
- **Services and apps:**

| Service / app | Owns (data and behaviour) | Features | Talks to (sync / async) |
| --- | --- | --- | --- |
| {{booking-service}} | {{slots, bookings}} | {{F1, F2}} | {{notification-service (async, events)}} |

- **Data stores:** {{...}}. **Hosting:** {{...}}. **Client platforms:** {{...}}.

## 5. Build, buy or open source

| Capability | Options | Recommendation | Cost | Lock-in and exit |
| --- | --- | --- | --- | --- |
| {{sign-in}} | {{build / Auth0 / Keycloak}} | {{...}} | {{...}} | {{...}} |

## 6. Non-functional requirements

| Need | Requirement for MVP | Later | Features affected |
| --- | --- | --- | --- |
| {{scale}} | {{50 bookings per second peak}} | {{...}} | {{...}} |
| {{availability}} | {{...}} | {{...}} | {{...}} |
| {{security and privacy}} | {{...}} | {{...}} | {{...}} |
| {{observability}} | {{...}} | {{...}} | {{...}} |
| {{running cost}} | {{...}} | {{...}} | {{...}} |

## 7. Spikes

Questions to answer with a short, time-boxed experiment before committing to the design.

| ID | Question | Features | Timebox | Decides |
| --- | --- | --- | --- | --- |
| SP1 | {{can the calendar API push changes within 5 s?}} | {{F3}} | {{2 days}} | {{sync vs polling for F3}} |

## 8. Feature review

| Feature | Effort | Technical risk | Blocker | Notes (split, reorder, prerequisites) |
| --- | --- | --- | --- | --- |
| {{F1}} | {{M}} | {{medium}} | {{no / T1 / SP1}} | {{...}} |

Effort: `S` days, `M` 1–2 weeks, `L` 3–4 weeks, `XL` split it. An estimate, not a promise.

## 9. Team and delivery

- **Skills missing:** {{...}}
- **Suggested build order:** {{follows dependencies and risk: riskiest spikes first}}

## 10. Decisions for the founder

| # | Decision | Options | CTO recommendation |
| --- | --- | --- | --- |
| D1 | {{...}} | {{...}} | {{...}} |

## 11. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{...}} | {{risk / performance / security / simplification}} | {{S/M/L}} | pending |
