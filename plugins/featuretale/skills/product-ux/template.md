---
# featuretale product UX. Written by /product-ux; status via product.sh only.
featuretale_version: {{version}}
product: {{product-slug}}
designer: {{name}}
status: draft
updated: {{date}}
---

# {{Product name}}: product UX

> The experience across the whole product: navigation, key journeys, design principles and
> the design-system foundation every feature builds on. Each feature's `/feature-ux` follows
> it. Low-fi mockups of the key screens are in `ux/` (open `ux/index.html`). Decisions are
> tagged **[founder]**, **[standard]** (guideline cited), **[research]** (with a link) or
> **[assumption]**.

## 1. Inputs

- **Personas:** {{P1..., with their context: device, place, time pressure, skill}}
- **Must use cases:** {{UC1...}}
- **Platforms:** {{web, iOS, Android, desktop}}; **first market and languages:** {{...}}

## 2. Design principles

3–5 principles that settle trade-offs, each with what it means in practice.

1. **{{Speed over completeness at the desk}}**: {{a receptionist books in 3 taps; details can be added later}}

## 3. Information architecture

- **Navigation model:** {{tab bar with 4 items / sidebar / single flow}}, per platform.
- **Screen map:**

```mermaid
flowchart TD
  Home --> Calendar --> Booking
  Home --> Patients
```

Key screens (the ones the must use cases pass through):

| ID | Screen | Personas | Use cases | Mockup | States |
| --- | --- | --- | --- | --- | --- |
| SC1 | {{Today's calendar}} | {{P1}} | {{UC1}} | {{ux/sc1-calendar.html}} | {{default, loading, empty, error}} |

## 4. Key journeys

For each must use case: the flow, the step count, and where users are likely to drop off.

### UC1: {{title}}

```mermaid
flowchart LR
  SC1 -->|{{tap free slot}}| SC2 -->|{{confirm}}| Done
```

- **Steps to goal:** {{3}}. **Risk points:** {{...}}

## 5. Design-system foundation

Neutral foundations; the brand is applied on top.

| Area | Decision | Source |
| --- | --- | --- |
| Type scale | {{e.g. 12 / 14 / 16 / 20 / 24 / 32}} | {{...}} |
| Spacing | {{4-point grid}} | {{...}} |
| Colour roles | {{text, surface, primary, danger, success, focus: contrast pairs meeting WCAG}} | {{standard}} |
| Core components | {{button, text field, select, date picker, list row, card, dialog, toast, empty state, error state, skeleton}} | {{...}} |
| Build on | {{existing library: Material 3 / Cupertino / shadcn / own}} | {{CTO review}} |

## 6. Content and voice

- **Tone:** {{plain, calm, second person}}. **Terms:** {{glossary terms from product.md}}
- **Errors:** {{say what happened and what to do; never blame the user}}
- **Formats:** {{dates, times, money, names, addresses for the first market}}

## 7. Accessibility and localisation

- **Target:** {{WCAG 2.2 AA}} [standard]; {{legal requirements in the first market}}
- **Languages and directions:** {{en; ar (right to left) later}}

## 8. UX risks and usability tests

| Risk | Use cases | Test | When |
| --- | --- | --- | --- |
| {{receptionists won't trust auto-suggested slots}} | {{UC1}} | {{5-user test of the SC1 mockup}} | {{before F1's BRD}} |

## 9. Notes per feature

What each feature's `/feature-ux` must follow or resolve (copied into the seeds).

| Feature | UX notes |
| --- | --- |
| {{F1}} | {{uses SC1 and SC2; one-handed on mobile; slot hold visible}} |

## 10. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{...}} | {{ux / simplification / risk}} | {{S/M/L}} | pending |
