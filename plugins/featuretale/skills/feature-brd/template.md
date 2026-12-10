---
doc: brd
feature: {{slug}}
owner: "{{owner}}"
status: draft            # mirrors tracker.md; tracker.md is the source of truth
ticket: "{{ticket}}"
---

# BRD: {{Feature title}}

## 1. Problem

{{Who has the problem today, what it costs them, what they do instead.}}

## 2. Users and platforms

| Persona | Need | Platforms |
| --- | --- | --- |
| {{persona}} | {{need}} | {{web / iOS / Android}} |

## 3. Goals and KPIs

| KPI | Baseline | Target | Measured by |
| --- | --- | --- | --- |
| {{e.g. call connect rate}} | {{today or "unknown"}} | {{number}} | {{event / query / dashboard}} |

## 4. Scope

**In scope**

- {{item}}

**Out of scope (this release)**

- {{item}}

## 5. User stories and acceptance criteria

### US-1: {{As a <persona>, I want <capability> so that <benefit>}}

- **AC-1:** Given {{context}}, when {{action}}, then {{observable result}}.
- **AC-2:** Given ..., when ..., then ...

### US-2: {{...}}

- **AC-3:** Given ..., when ..., then ...

## 6. Constraints

- {{deadline, compliance, legal, budget, or "none stated"}}

## 7. Stakeholders and dependencies

| Who / what | Role or dependency |
| --- | --- |
| {{name or team}} | {{approver / consulted / depends on X}} |

## 8. Release plan

{{feature flag name, beta cohort, phased rollout, or "not decided" (see Open questions)}}

## 9. Risks

| Risk | Likelihood | Impact | Mitigation |
| --- | --- | --- | --- |
| {{risk}} | {{L/M/H}} | {{L/M/H}} | {{mitigation}} |

## 10. Assumptions

> Things nobody confirmed. Confirm or correct each before approval.

- {{assumption}}

## 11. Open questions

| # | Question | For | Status |
| --- | --- | --- | --- |
| Q1 | {{question}} | {{owner name}} | open |

## 12. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{suggestion}} | {{scope / ux / risk / ...}} | {{S/M/L}} | pending |
