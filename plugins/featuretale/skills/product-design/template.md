---
# featuretale product design. Written by /product-design; status via product.sh only.
featuretale_version: {{version}}
product: {{product-slug}}
owner: {{founder or product manager}}
status: draft
updated: {{date}}
---

# {{Product name}}: product design

> How the product in `product.md` is used, and the features that build it, sliced into
> releases. Every use case serves a persona and a goal; every feature serves a use case.
> `product.sh check` verifies the links. IDs never change once used; drop a row by marking
> it *dropped* instead of reusing its ID.

## 1. Starting point

- **Product:** {{one-line summary from product.md}}
- **Personas:** {{P1 name, P2 name...}}
- **Goals:** {{G1 short, G2 short...}}
- **v1 scope (from product.md):** {{...}}

## 2. Use cases

What each persona does with the product, as outcomes, not screens. Priority: must, should,
could (for the first release).

| ID | Use case | Persona | Goals | Priority | Notes |
| --- | --- | --- | --- | --- | --- |
| UC1 | {{receptionist books a returning patient}} | {{P1}} | {{G1}} | {{must}} | {{...}} |

## 3. Key journeys

The main path and what goes wrong, for each `must` use case.

### UC1: {{title}}

1. {{step: who does what, what the system does}}
2. {{...}}

- **Edge cases:** {{no free slot; patient double-booked; network drops mid-booking}}
- **Rules:** {{business rules that apply, e.g. cancel up to 24 h before}}

## 4. Capability map

Groups of features (epics), each named for what it enables.

| Epic | Enables | Use cases |
| --- | --- | --- |
| {{Scheduling}} | {{find and hold slots}} | {{UC1, UC3}} |

## 5. Features

One row per feature: a piece of work one team can build, review and ship (usually 1–4
weeks). Slice: `MVP`, `R2`, `R3`... or `Later`. A feature never depends on one in a later
slice. Ready: `yes` once the CTO review raises no open blocker on it.

| ID | Feature | Epic | Use cases | Slice | Depends on | Service / repo | Size | Ready |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| F1 | {{slot search}} | {{Scheduling}} | {{UC1}} | {{MVP}} | {{-}} | {{booking-service}} | {{M}} | {{yes}} |

Size is an estimate: `S` (days), `M` (1–2 weeks), `L` (3–4 weeks), `XL` (split it).

## 6. Feature notes

For each MVP feature (others when known).

### F1: {{title}}

- **What and why:** {{the outcome for the persona, and the use case it serves}}
- **In scope / out of scope:** {{...}} / {{...}}
- **Rules and edge cases:** {{...}}
- **Data it needs or creates:** {{...}}
- **Success signal:** {{the goal metric it moves}}
- **Open questions:** {{...}}

## 7. Release slices

| Slice | Features | What it proves | Goals it moves | Exit criteria |
| --- | --- | --- | --- | --- |
| MVP | {{F1, F2, F4}} | {{receptionists book faster than by phone}} | {{G1}} | {{10 clinics booking daily for 2 weeks}} |

## 8. Product-wide needs

| Need | Requirement | Source |
| --- | --- | --- |
| {{expected load}} | {{e.g. 200 clinics, 50 bookings each a day at launch}} | {{founder / assumption}} |
| {{platforms}} | {{web for staff, Android and iOS for patients}} | {{...}} |
| {{privacy and compliance}} | {{health data, consent, data stays in <region>}} | {{...}} |
| {{availability}} | {{...}} | {{...}} |
| {{accessibility, languages}} | {{...}} | {{...}} |

## 9. Services and repositories

From the CTO review: the proposed services or apps, what each owns, and its repo. Feature
seeds name their target from here.

| Service / app | Owns | Features | Repo |
| --- | --- | --- | --- |
| {{booking-service}} | {{slots, bookings}} | {{F1, F2}} | {{to be created}} |

## 10. CTO and UX review outcome

How each finding in `cto-review.md` and `ux-design.md` was handled.

| Review item (T-n, SP-n, UX finding) | Decision (accepted, changed, rejected, later) | What changed here |
| --- | --- | --- |
| {{T1}} | {{accepted}} | {{F2 split into F2 and F7; F7 moved to R2}} |

## 11. Risks, assumptions, open questions

- {{...}}

## 12. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{...}} | {{scope / ux / risk / simplification}} | {{S/M/L}} | pending |
