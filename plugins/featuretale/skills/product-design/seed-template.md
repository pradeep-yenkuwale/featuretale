---
# featuretale feature seed. Written by /product-design; read by /feature-brd in the target repo.
featuretale_version: {{version}}
product: {{product-slug}}
id: {{F1}}
title: {{feature title}}
slice: {{MVP}}
target: {{service or app name}}
repo: {{repo name, or empty until it exists}}
feature: {{feature slug in that repo, set by /feature-brd}}
status: ready
updated: {{date}}
---

# {{F1}}: {{feature title}}

> A starting point for `/feature-brd`, not a BRD. The BRD's owner turns it into stories and
> acceptance criteria in the target repo. Source docs: `../product.md`,
> `../product-design.md`, `../cto-review.md`, `../ux-design.md`.

## Why

- **Personas:** {{P1 receptionist}}
- **Use cases:** {{UC1 receptionist books a returning patient}}
- **Goals and metrics:** {{G1 median booking time < 60 s}}

## What

{{2–5 lines: the outcome, the main flow, the rules that matter}}

- **In scope:** {{...}}
- **Out of scope:** {{...}}
- **Edge cases known so far:** {{...}}

## Depends on

- {{F-ids and what each provides, or "nothing"}}

## Technical notes (from the CTO review)

- {{challenges, spikes, build-vs-buy decisions, non-functional needs for this feature}}

## UX notes (from the product UX review)

- {{screens it uses (SC-n in ../ux-design.md), journey steps, states, design-system parts; /feature-ux starts from these}}

## Open questions

- {{...}}
