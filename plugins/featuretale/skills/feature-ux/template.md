---
# featuretale UX spec. Written by /feature-ux; status lives in tracker.md (tracker.sh only).
feature: {{slug}}
designer: {{name}}
status: draft
updated: {{date}}
---

# UX: {{Feature title}}

> How this feature looks and behaves for each persona: screens, flows, every state,
> interactions and copy. Low-fi mockups are in `ux/` (open `ux/index.html`). The HLD, LLD,
> build and review all check the UI against this doc. Decisions are tagged **[brd]** (from
> the BRD), **[design system]** (from the repo's components or tokens), **[standard]**
> (WCAG or platform guideline, cited), **[research]** (with a link) or **[assumption]**.

## 1. Inputs

- **BRD:** {{stories US-n and ACs AC-n this covers}}
- **Product UX:** {{ux-design.md sections this follows, or "none"}}
- **Design system in the repo:** {{component library, tokens, existing screens reused, with paths}}
- **Platforms and breakpoints:** {{web 390 / 768 / 1200; iOS; Android}}

## 2. Flows

One flow per story. Mermaid: screens are nodes, user actions and system results are edges.

```mermaid
flowchart LR
  SC1[{{Screen}}] -->|{{action}}| SC2[{{Screen}}]
  SC2 -->|{{error}}| SC2e[{{Error state}}]
```

Steps to the goal: {{n}} (target: as few as the story allows).

## 3. Screens

States: `default`, `loading`, `empty`, `error`, `offline`, `no-permission`, `partial`,
`success`, `disabled`. Every screen has `default`; list every other state it can be in.

| ID | Screen | Purpose | Stories | Mockup | States | Components reused |
| --- | --- | --- | --- | --- | --- | --- |
| SC1 | {{Booking form}} | {{book a slot}} | {{US-1}} | {{ux/sc1-booking-form.html}} | {{default, loading, error, success}} | {{Button, TextField (src/ui/)}} |

## 4. Screen details

### SC1: {{Booking form}}

- **Layout:** {{regions top to bottom; what moves at each breakpoint}}
- **Content and copy:** {{titles, labels, helper text, button text, error messages (exact words)}}
- **Interactions:** {{tap, submit, swipe, keyboard; what is disabled and when; optimistic or not}}
- **Validation:** {{field rules, when they show (on blur, on submit), message per rule}}
- **States:** {{what each state shows and how the user gets out of it}}
- **Data shown:** {{fields, formats (dates, money, time zones), truncation, sorting, paging}}

## 5. Accessibility

Target: {{WCAG 2.2 AA}} [standard].

- **Keyboard and focus:** {{tab order, focus on open/close/errors, no traps}}
- **Screen readers:** {{labels, roles, live regions for async results and errors}}
- **Contrast and size:** {{text 4.5:1, controls 3:1, touch targets 44x44 or 24x24 minimum}}
- **Motion, zoom, text size:** {{respects reduced motion; works at 200% zoom and large text}}

## 6. UX criteria

Checkable statements the build tests and the review verifies. Name tests after them
(`UX-1: ...`), like acceptance criteria.

| ID | Criterion | Screens | How it is checked | Source |
| --- | --- | --- | --- | --- |
| UX-1 | {{The submit button is disabled until every required field is valid}} | {{SC1}} | {{component test}} | {{brd AC-2}} |
| UX-2 | {{A failed booking shows the reason and a retry, and keeps what the user typed}} | {{SC1}} | {{component test}} | {{standard: error recovery}} |

## 7. Analytics

| Event | When | Properties | Goal metric |
| --- | --- | --- | --- |
| {{booking_submitted}} | {{submit tapped}} | {{slot_type}} | {{G1 / KPI-1}} |

## 8. Open questions and assumptions

- {{...}}

## 9. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{...}} | {{ux / quality / simplification}} | {{S/M/L}} | pending |
