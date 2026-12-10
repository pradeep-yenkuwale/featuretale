---
doc: idea
slug: {{slug}}
author: "{{name}}"
created: {{YYYY-MM-DD}}
status: draft            # draft | ready | parked | dropped | promoted
---

# Idea: {{Idea title}}

## 1. Problem

{{Who has the problem today, what it costs them, how they deal with it now.}}

## 2. Users

| Persona | Need | Today's workaround |
| --- | --- | --- |
| {{persona}} | {{need}} | {{workaround}} |

## 3. Success signals

- {{direction of change, e.g. "fewer missed follow-ups"; numeric targets belong in the BRD}}

## 4. Known constraints

- {{deadline / platform / budget / must-use tech, or "none stated"}}

## 5. Research

**Codebase (reuse candidates)**

| Path | What it is | How it helps |
| --- | --- | --- |
| {{path}} | {{module / API / pattern}} | {{reuse / extend / conflicts}} |

**Comparable products** ({{"web search not available" if skipped}})

| Product | How it solves this | Source |
| --- | --- | --- |
| {{product}} | {{approach}} | {{URL}} |

## 6. Options considered

| # | Approach | Value | Effort (est.) | Main risks | MVP version |
| --- | --- | --- | --- | --- | --- |
| O1 | {{approach}} | {{value}} | {{S/M/L}} | {{risks}} | {{smallest useful version}} |

## 7. Chosen direction

{{Option(s) chosen, combined how, and why. The MVP to build first.}}

## 8. Rejected options

| # | Why not |
| --- | --- |
| O2 | {{one-line reason}} |

## 9. Open questions

| # | Question | For | Status |
| --- | --- | --- | --- |
| Q1 | {{question}} | {{name}} | open |

## 10. AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{suggestion}} | {{scope / risk / process / ...}} | {{S/M/L}} | pending |

## 11. Suggested slug

`{{slug}}` → next: `/feature-brd {{slug}}`
