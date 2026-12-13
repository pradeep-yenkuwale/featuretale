# Review checklist

Used by the `feature-reviewer` subagent and `/feature-review`. Check each item against the
diff (`git diff <base>...HEAD`) and the spec docs. Every finding needs `file:line`, what is
wrong, and the fix. Severity:

- **Blocker:** must be fixed before the PR/MR. Wrong behaviour, missing AC test, failing tests,
  coverage below gate, security hole, data loss risk, irreversible migration, design deviation
  that is not logged.
- **Major:** should be fixed before merge; a reviewer would likely reject the PR/MR without it.
- **Minor:** style, naming, small clarity improvements.

Each item below is **PASS**, **FAIL** or **NOT-EVALUATED**. An item whose reference
defines nothing (e.g. the HLD names no metrics, there are no migrations, the spec has no ACs)
is **NOT-EVALUATED with that reason**. It does not pass by default. FAIL on a gate item is
a Blocker.

## 1. Completeness

- [ ] Every plan task (or spec task) is `done` and has a commit in `<base>..HEAD`.
- [ ] Every BRD story is implemented; nothing out of scope was added.
- [ ] Every `AC-n` maps to at least one passing test named `AC-n: ...` at the level
      `ac_test_level` in `_project.md` (`e2e`, `integration` or `unit-mocked`); bug fixes: a
      `BUG-<id>: ...` reproduction test. Evidence: `ac-coverage.sh` + the test run.

## 2. Design conformance (feature)

- [ ] API shapes, status codes and error codes match `lld.md` §API specs and §error matrix.
- [ ] Schema and migrations match `lld.md` §data model; each migration has a rollback.
- [ ] Connections match the HLD's service interaction map (§3a): no call to a service,
      queue, topic, shared database or external provider that the map doesn't list, and
      every outbound call has the timeout, retry and failure handling the map gives. An
      unplanned connection or a call without a timeout → Major.
- [ ] Every query the code adds is served by an index or key from the LLD's access
      patterns (§4.0); a query with no matching index on a growing table → Major. Schema
      changes are backward compatible (no rename or drop in the same release as the code
      change).
- [ ] Models and module interfaces match the LLD (§2b), and calls between modules follow
      its internal call graph and allowed direction (§6a). A module calling another
      feature's implementation instead of the interface → Major.
- [ ] State machine transitions match `lld.md` §states.
- [ ] Every deviation from the LLD is recorded in the tracker's Decisions & changes log
      (an unlogged deviation is a Blocker).
- [ ] A `skipped` HLD or LLD: the diff introduces none of that stage's signs (conventions
      §4.9: new table or migration, new or changed API, new queue/topic/event, new
      integration, auth/PII change, new infrastructure...) without a logged `skip-check:`
      decision or a "Despite:" note in the skip reason. An unrecorded sign is a **Major**
      finding.
- [ ] A `skipped` HLD or LLD: its checks use the section that absorbed it (*Architecture
      notes* in `lld.md`, the impact map and interfaces in `plan.md`). Anything nothing
      covers is NOT-EVALUATED ("HLD skipped: <reason>"), not PASS.
- [ ] Security, error handling, performance hot spots and observability match what `hld.md`
      defines (auth checks, PII handling, metrics/logs/alerts named in the HLD). Each part the
      HLD leaves empty is NOT-EVALUATED ("HLD defines no alerts"), not PASS.

- [ ] Load test (if run): the findings in `loadtest.md` are fixed or accepted by a named
      person, and no task changed code after the load test without a re-run or a recorded
      re-confirmation. Performance targets with no load test → NOT-EVALUATED, never PASS.

- [ ] `architectures/_service.md` reflects every exposed API or event, dependency and store
      the diff adds, changes or removes, with evidence (conventions §15). Missing → Major.

## 2a. UI against the UX spec (feature with `ux.md`)

- [ ] Every screen in `ux.md` that the diff touches exists, with the layout, components and
      exact copy (titles, labels, buttons, errors, empty states) the spec and mockup give.
- [ ] Every state the Screens table lists is implemented and reachable: loading, empty,
      error (with a way out and input kept), offline, no permission, partial, success. A
      missing state → Major.
- [ ] Components and tokens come from the repo's design system as `ux.md` names them; a new
      one-off component or hard-coded colour, spacing or font where a token exists → Minor
      (Major if it duplicates an existing component).
- [ ] Accessibility as `ux.md` §5 says: labels and roles, focus order and focus after
      actions, live regions for async results, contrast, touch targets, reduced motion.
      An unlabelled control or a keyboard trap → Major.
- [ ] Every `UX-n` has a passing test named after it, or is marked manual with who checked it.
- [ ] Analytics events in `ux.md` §7 are sent with the named properties.
- [ ] `ux` is `not_needed` but the diff changes UI → Major ("UI changed, no UX spec").

## 3. Correctness and robustness

- [ ] Edge cases from the BRD and LLD (empty, error, offline, timeout, concurrent) are handled.
- [ ] Idempotency and race conditions handled as designed.
- [ ] Errors are not swallowed; user-facing errors are clear; logs have no secrets or PII.
- [ ] Resource cleanup (connections, listeners, timers, files).

## 4. Tests and coverage

- [ ] Full test suite and lint pass.
- [ ] No previously passing test now fails; no existing test was weakened or deleted without
      a logged reason.
- [ ] Changed-line coverage ≥ `gate_changed_line_coverage` in `_project.md`, as reported by
      `changed-coverage.sh` (PASS / FAIL / NOT-EVALUATED; never an estimate).
- [ ] Test first: every done task has red evidence (`tracker.sh red-check`, the mini-spec
      Log, or the failing output in `bugfix.md`). Missing → Major; "not observed" →
      NOT-EVALUATED with its reason.
- [ ] Tests assert behaviour, not implementation details; no sleeps/flaky timing.
- [ ] Impact-map items: each has passing tests after the change (tick per item in review.md).

## 4a. Reuse, dependencies and complexity (conventions §13)

- [ ] No function, method or block the branch added or changed is above `complexity_max`
      (`code-check.sh complexity`). Over the limit → Major.
- [ ] No new circular dependency (`code-check.sh deps`); imports go feature → shared, never
      back. A cycle through changed files → Blocker; a wrong-direction import → Major.
- [ ] No duplicated logic: existing helpers and services are reused, not reimplemented;
      logic repeated within the feature is extracted. Duplication → Major (cite the
      existing `file:line`).
- [ ] No magic strings or numbers where a constant or enum exists or the value repeats → Major.
- [ ] New shared code sits in `shared_paths` and depends on nothing feature-specific.
- [ ] Design patterns are the repo's existing ones or named in the LLD; unnecessary
      abstraction → Minor.
- [ ] Names the branch adds say their responsibility: functions name their job, variables
      and object keys name the domain thing (*first name*, *last name*, not *name1*, *data*,
      *obj*, *temp*) in the language's and repo's casing, and the same concept has the same
      name as elsewhere in the code and the LLD. Vague or inconsistent names in new public code → Major; elsewhere → Minor.
- [ ] `code-check.sh comments` lists nothing, or each listed comment has a `comment kept:`
      reason in the tracker log. No comment on a single enum member, map/object entry or
      list item; no "same as above" wording; no naming stories; facts about other services
      are in `_service.md`, not comments.
- [ ] Comments in the diff explain purpose and need (what the block is for, why it's
      needed), at most 3 lines per function or block, none on obvious code. Change history
      in comments ("added for T3", "updated:", "changed from") → Major. A changed block
      whose existing comment is now wrong, or got an appended second comment instead of an
      edit → Major. Comments that restate the code or run over 3 lines → Minor.

## 5. Hygiene

- [ ] No secrets, keys, tokens or credentials.
- [ ] No debug output, leftover `TODO`/`FIXME`, commented-out code.
- [ ] No unrelated changes (formatting churn, other features).
- [ ] Commit messages follow the convention (`feat(<slug>): <Tn> <title>` or `_project.md`).
- [ ] Config and feature flags have the defaults the LLD specifies.

## 6. Small change / bug fix

- [ ] Small change: matches `mini-spec.md` (problem, AC, impact map, tasks), nothing more.
- [ ] Small change with an API or data change: method, path, auth, request, responses and
      error codes match the mini-spec **Contract**; a migration has a rollback.
- [ ] Small change: each **Concerns** row holds in the diff (authorization enforced,
      validation, no-op behaviour, side effects, audit, observability, compatibility).
      A row marked `n/a — <why>` is NOT-EVALUATED with that reason. An API or data change
      with no Contract or Concerns section is a Major finding.
- [ ] Bug fix: a test reproduces the bug and failed before the fix; root cause in `bugfix.md`
      matches the change; regression check recorded; no unrelated refactors.
