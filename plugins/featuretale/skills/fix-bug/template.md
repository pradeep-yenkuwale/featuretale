---
doc: bugfix
bug: "{{id}}"
slug: {{slug}}
branch: bugfix/{{id}}-{{slug}}
owner: "{{owner}}"
severity: {{critical | high | medium | low}}
status: investigating     # investigating | reproduced | fixed | review-go | review-no-go | done
date: {{date}}
---

# Bug {{id}}: {{title}}

## Symptom

- **Actual:** {{what happens}}
- **Expected:** {{what should happen}}
- **Environment / version:** {{...}}
- **Frequency / affected users:** {{...}}

## Reproduction

1. {{step}}
2. {{step}}

## Failing test

- Test: `BUG-{{id}}: {{behaviour}}` in `{{path}}`
- Before fix:

```text
{{failure output}}
```

- After fix: {{pass}}

## Root cause

{{Why it happens, not just where. Since when, if known (commit / release).}}

## Fix

- {{what changed}} (`{{file:line}}`)
- Commit: {{sha}}

## Regression check

| Suite | Before | After |
| --- | --- | --- |
| {{touched components}} | {{n passed}} | {{n passed}} |
| Full suite | | {{n passed}} |
| Lint | | {{clean}} |

## Similar spots

- {{file:line, same pattern, fixed / not fixed (why)}}

## Assumptions and open questions

- {{...}}

## AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{e.g. alert on error rate of X}} | {{observability}} | {{S}} | pending |
