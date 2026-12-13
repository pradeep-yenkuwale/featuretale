---
doc: review
feature: {{slug}}
kind: {{feature | small-change | bugfix}}
branch: {{branch}}
base: {{base}}
reviewed_at: {{date}}
verdict: {{GO | GO — N gates not evaluated | NO-GO}}
not_evaluated: {{0}}
ac_test_level: {{e2e | integration | unit-mocked}}
---

# Review: {{Feature title}}

## Verdict: **{{GO | GO — N gates not evaluated | NO-GO}}**

{{One or two sentences: why.}}

| Blockers | Majors | Minors | Gates not evaluated |
| --- | --- | --- | --- |
| {{n}} | {{n}} | {{n}} | {{n}} |

## Mechanical checks

Every check is **PASS**, **FAIL** or **NOT-EVALUATED** (with the reason). Copy script results
exactly.

| Check | Result | Detail |
| --- | --- | --- |
| Plan tasks done with commits | {{PASS}} | {{11/11}} |
| Test suite | {{PASS}} | {{412 passed, 0 failed}} |
| Lint | {{PASS}} | {{clean}} |
| Changed-line coverage (`changed-coverage.sh`) | {{PASS / FAIL / NOT-EVALUATED}} | {{93.4% of 152 lines, gate 90% / reason}} |
| ACs with a named test (`ac-coverage.sh`, level {{ac_test_level}}) | {{PASS}} | {{7/7 found, all passed in the test run}} |
| Complexity ≤ {{complexity_max}} (`code-check.sh complexity`) | {{PASS / FAIL / NOT-EVALUATED}} | {{all changed functions within limit / src/x.ts:42 handleRefund 8}} |
| Comment rules (`code-check.sh comments`) | {{PASS / FAIL / NOT-EVALUATED}} | {{none / src/x.ts:12-13 entry, comparison}} |
| No new circular dependencies (`code-check.sh deps`) | {{PASS / FAIL / NOT-EVALUATED}} | {{none / refunds ↔ payments}} |
| Test first (`tracker.sh red-check`) | {{PASS / FAIL / NOT-EVALUATED}} | {{11/11 tasks with a logged red run / T4 missing / T6 not observed: reason}} |
| Baseline regressions | {{PASS}} | {{none}} |
| Secrets / debug / TODO in diff | {{PASS}} | {{none}} |
| Service context up to date (`_service.md`) | {{PASS / FAIL / NOT-EVALUATED}} | {{2 rows added (POST /refunds, payments-service) / n/a: no connection or data changes}} |
| UI matches the UX spec (`ux.md`) | {{PASS / FAIL / NOT-EVALUATED}} | {{6/6 UX criteria tested; all states present / n/a: ux not_needed, no UI files changed}} |
| Migrations reversible | {{PASS / NOT-EVALUATED}} | {{n/a: no migrations}} |
| Behaviour under load (`loadtest.md`) | {{PASS / FAIL / NOT-EVALUATED}} | {{within targets up to 180 rps (160 users); knee ~200 users; recovered / n/a: no performance targets / skipped: reason}} |
| Observability matches HLD | {{PASS / FAIL / NOT-EVALUATED}} | {{n/a: HLD defines no metrics}} |
| Commit convention | {{PASS}} | |

## Not evaluated

> Gates that could not run. Each needs the signer's explicit acceptance (logged in the tracker).

| Gate | Reason | Accepted by |
| --- | --- | --- |
| {{changed-line coverage}} | {{no per-line coverage data (coverage_detail empty)}} | {{name, date}} |

## Findings

| # | Severity | Location | Problem | Fix |
| --- | --- | --- | --- | --- |
| R1 | {{Blocker}} | `{{file:line}}` | {{what is wrong}} | {{how to fix}} |

## Acceptance criteria → tests

| AC | Test(s) | Result |
| --- | --- | --- |
| AC-1 | `{{AC-1: ...}}` in `{{path}}` | {{pass ✓}} |

## Impact map check

| Item (from lld.md §10) | Tests after change | ✓/✗ |
| --- | --- | --- |
| {{UserService.getProfile}} | {{user.service.spec.ts}} | ✓ |

## Accepted gaps

- {{gap the developer explicitly accepted, with reason, or "none"}}

## AI suggestions (follow-ups, non-blocking)

| # | Ticket title | Why | Size | Decision |
| --- | --- | --- | --- | --- |
| S1 | {{title}} | {{reason}} | {{S/M/L}} | pending |

## {{PR | MR}} description

> Ready to paste. Also saved as `pr-description.md`.

```markdown
## {{Feature title}}

{{Two-sentence summary from the BRD problem and scope.}}

### Design docs
- BRD: architectures/{{slug}}/brd.md
- HLD: architectures/{{slug}}/hld.md
- LLD: architectures/{{slug}}/lld.md
- Plan & tracker: architectures/{{slug}}/plan.md, architectures/{{slug}}/tracker.md
- Review: architectures/{{slug}}/review.md ({{GO | GO — N gates not evaluated: <list>}})

### What changed
- {{bullet per milestone or main change}}

### Tests
- {{n}} acceptance-criteria tests (AC-1 … AC-n) at {{ac_test_level}} level, all passing
- Changed-line coverage {{x}}% (gate {{y}}%), or "not evaluated: <reason>"

### Rollout
- {{feature flag / migration notes / rollback}}

{{Ticket: PROJ-123}}
```
