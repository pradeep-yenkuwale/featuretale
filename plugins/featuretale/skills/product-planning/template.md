---
# featuretale product document. Written by /product-planning; status via product.sh only.
featuretale_version: {{version}}
product: {{product-slug}}
title: {{Product name}}
owner: {{founder name}}
status: draft
updated: {{date}}
---

# {{Product name}}: product document

> What this product is, for whom, and why it should exist. `/product-design` turns it into
> use cases and features. Every claim is tagged: **[founder]** said by the founder,
> **[research]** checked, with a link, **[assumption]** not yet tested (also listed under
> Assumptions). Nothing here is invented.

## 1. One-line summary

{{For <who>, who <struggle>, <product> is a <category> that <key benefit>. Unlike <current
alternative>, it <main difference>.}}

## 2. Problem

- **The problem:** {{what goes wrong, for whom, how often}} [founder]
- **Why it matters:** {{cost of the problem: time, money, risk, missed opportunity}}
- **Why now:** {{what changed: technology, regulation, market, behaviour}}
- **Evidence:** {{interviews, data, own experience, research links}}

## 3. Target users

Who has the problem. Personas are the people who use the product; buyers and other
stakeholders are listed too when they differ. `/product-design` writes use cases per persona.

| ID | Persona / segment | Role (user, buyer, admin, partner) | Context and need | How they cope today | Evidence |
| --- | --- | --- | --- | --- | --- |
| P1 | {{e.g. clinic receptionist}} | {{user}} | {{books 40 appointments a day by phone}} | {{paper diary, WhatsApp}} | {{founder}} |

**Market type:** {{B2C / B2B / B2B2C / marketplace / internal}}. **First market:**
{{country, region, language, industry}}.

## 4. Jobs to be done

What each persona is trying to get done, in their words, not as features.

| Persona | When... | I want to... | So that... |
| --- | --- | --- | --- |
| {{P1}} | {{a patient calls to rebook}} | {{see free slots at once}} | {{the call ends in under a minute}} |

## 5. Alternatives and competitors

| Alternative | Type (direct, indirect, do nothing) | Strengths | Gaps we address | Source |
| --- | --- | --- | --- | --- |
| {{name}} | {{direct}} | {{...}} | {{...}} | {{link, or "founder"}} |

## 6. Value proposition and positioning

- **Core value:** {{the one outcome users get}}
- **Differentiators:** {{why us, not the alternatives}}
- **What we will not do:** {{deliberate non-goals that keep the product focused}}

## 7. Business model

- **Who pays:** {{persona or segment}}. **Pricing idea:** {{subscription, per seat, commission, free + paid tier}} [assumption]
- **Acquisition channels:** {{how the first 100 customers arrive}}
- **Key costs:** {{infrastructure, third-party APIs, support, compliance}}

## 8. Goals and success metrics

Each goal is measurable. `/product-design` links every use case to at least one goal.

| ID | Goal | Metric | Target and timeframe | Evidence |
| --- | --- | --- | --- | --- |
| G1 | {{receptionists book faster}} | {{median booking time}} | {{< 60 s within 3 months of launch}} | {{assumption}} |

**North-star metric:** {{the one number that shows the product delivers its core value}}

## 9. Scope of the first release

- **In v1:** {{capabilities, not features yet}}
- **Later:** {{...}}
- **Never:** {{...}}

## 10. Constraints

| Kind | Constraint | Evidence |
| --- | --- | --- |
| {{budget / timeline / team / platform / regulation / data residency / language}} | {{e.g. launch in 4 months with 2 developers}} | {{founder}} |

## 11. Risks

| Risk | Type (market, product, technical, legal, financial) | Likelihood | Impact | How to reduce it |
| --- | --- | --- | --- | --- |
| {{users keep using WhatsApp}} | {{market}} | {{M}} | {{H}} | {{WhatsApp import in v1}} |

## 12. Assumptions

Beliefs not yet tested. Each one says how to test it cheaply.

| # | Assumption | If wrong | How to test | Status |
| --- | --- | --- | --- | --- |
| A1 | {{clinics will pay $20 a month}} | {{no revenue model}} | {{5 pre-orders from a landing page}} | {{open}} |

## 13. Open questions

- {{question}} (for {{founder / advisor / legal}})

## 14. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{...}} | {{scope / risk / ux / process}} | {{S/M/L}} | pending |

## 15. Glossary

| Term | Meaning |
| --- | --- |
| {{term}} | {{meaning used across all docs}} |
