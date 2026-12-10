---
doc: plan
feature: {{slug}}
owner: "{{owner}}"
status: draft            # mirrors tracker.md; tracker.md is the source of truth
lld: ./lld.md
---

# Plan: {{Feature title}}

## Definition of done (every task)

- [ ] Tests listed in the task written **first** and seen failing (red), then passing (green)
- [ ] Verify command passes
- [ ] Baseline tests for touched components still pass (no regressions)
- [ ] Lint clean
- [ ] Tracker updated in the same commit: `feat({{slug}}): <Tn> <title>`
- {{extra items from the interview}}

## Milestones

| Milestone | Tasks | Goal |
| --- | --- | --- |
| M1 {{name}} | T1–T{{n}} | {{goal}} |

## Design notes (only if the LLD and/or HLD was skipped; delete otherwise)

> {{LLD / HLD}} skipped by {{name}}: {{reason}}. This section stands in for it.

**Impact map** (LLD skipped)

| Existing item | Callers / consumers | Existing tests | Risk |
| --- | --- | --- | --- |
| `{{item}}` | {{files}} | {{tests or "none"}} | {{high / medium / low}} |

**Interfaces per task** (LLD skipped): each task below names the exact API shape, schema
change and error cases it introduces.

**Architecture notes** (HLD skipped too): components touched, data flow, integrations,
security, observability.

## Tasks

### T1: {{Characterisation tests for <high-risk item>}}

- **Goal:** lock in current behaviour of `{{item}}` before changing it.
- **LLD:** `lld.md §10` (impact map)
- **After:** none
- **Owner:** {{name}}
- **Tests to add (first):**
  - `{{test name}}` in `{{path}}`
- **Files:** `{{path}}`
- **Verify:** `{{cmd_test_file with path}}`

### T2: {{title}}

- **Goal:** {{one sentence}}
- **LLD:** `lld.md §{{n}}`
- **After:** T1
- **Owner:** {{name}}
- **Tests to add (first):**
  - `AC-1: {{description}}` in `{{path}}`
  - `{{unit test}}` in `{{path}}`
- **Files:** `{{path}}`, `{{path}}`
- **Verify:** `{{command}}`

### T{{n}}: Full suite and coverage

- **Goal:** full test suite green; changed-line coverage ≥ gate; every AC has a test.
- **After:** all
- **Verify:** `{{cmd_test}}` and `{{cmd_coverage}}`

## Coverage check

| BRD AC | Task(s) | Test name |
| --- | --- | --- |
| AC-1 | T2 | `AC-1: ...` |

## Assumptions

- {{assumption}}

## Open questions

| # | Question | For | Status |
| --- | --- | --- | --- |
| Q1 | {{question}} | {{name}} | open |

## AI suggestions

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{suggestion}} | {{process / risk / ...}} | {{S/M/L}} | pending |

## Review fix tasks

> Added by `/feature-review` after a NO-GO. Same format as above, ids `F1`, `F2`, ...
