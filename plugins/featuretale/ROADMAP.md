# featuretale roadmap

Every item here comes from running the shipped skills on a real product repository and
checking the result against that repository: a NestJS service with Jest, GitLab CI, a few
hundred unit tests, and an e2e suite that needs a running app. Nothing here is guesswork
about what a delivery flow "ought" to have.

## Status

| # | Item | Status |
| --- | --- | --- |
| 1 | Coverage example can't support the changed-line gate | **Included in 0.1.0** |
| 2 | AC evidence level hardcoded | **Included in 0.1.0** |
| 3 | Separate PASS / FAIL / NOT-EVALUATED | **Included in 0.1.0** |
| 4 | Profile staleness and version drift | **Included in 0.1.0** |
| 5 | `contract_tests:` in the profile | Planned (0.2.0) |
| 6 | Enforce the do-not-touch list | Planned (0.2.0) |

## The filter

An item earns a place here only if **something can mechanically verify it**.

A required template field whose answer nobody checks produces a paragraph, not a gate. The
review checklist used to show this failure: *"metrics/logs/alerts match what `hld.md`
defines"* was true by default when the HLD defined none.

Rejected on that basis, and so deliberately absent below: a required rollback paragraph, a
runtime cost budget, and a `manual-verified` evidence mode for repos with no test runner.
That last one would let the agent record its own grade, which is the hole featuretale exists to
close.

---

## Included in 0.1.0

### 1. The coverage example broke the coverage gate

The profile template suggested `--coverageReporters=json-summary`. That format has
per-file totals only, with no line numbers, so changed-line coverage cannot be computed
from it. Yet that number is what `gate_changed_line_coverage` measures and what
`/feature-review` treated as an automatic Blocker.

In practice: when coverage is collected over the whole source tree and only some of it is
tested, adding ten fully tested lines to a file sitting at 20% still reports about 20%. That
is a false Blocker against a 90% gate on nearly every feature. Developers then override,
and the habit of overriding wears down the gates that matter.

**Shipped:**
- lcov (`DA:` per-line records) is the coverage format, with reporter examples for jest,
  vitest, c8, pytest, flutter and go.
- New profile keys: `coverage_format`, `coverage_detail`, `coverage_verified`.
- `scripts/changed-coverage.sh` joins `git diff -U0` with the lcov file. The review copies
  its result instead of estimating.
- `/flow-setup` runs coverage once and confirms per-line data exists. If it doesn't, the
  profile says so and the gate reports NOT-EVALUATED instead of a number nobody measured.

### 2. The AC evidence level was hardcoded

The conventions required every acceptance criterion to have an integration or e2e test. In
a repo where unit tests must not reach a database, cache, queue or the network, and the e2e
suite needs a running app, a 100% AC gate had no legal way to pass.

**Shipped:**
- `ac_test_level: e2e | integration | unit-mocked` in the profile, plus
  `ac_test_level_evidence`, the reason that level fits this repo.
- The conventions, review checklist and `review.md` read that key instead of a hardcoded
  rule. `/flow-setup` establishes it once, using the repo as evidence.
- `scripts/ac-coverage.sh` checks that a test named after each `AC-n` (or `BUG-<id>`) exists.

### 3. Separate "passed" from "not evaluated"

The highest-leverage change, because it applies to every gate, present and future.

A gate that *could not* fail reported the same result as one that genuinely passed.

**Shipped:**
- Every mechanical check has three outcomes: **PASS / FAIL / NOT-EVALUATED** (conventions §11).
  The scripts print `result=` and exit 0 / 1 / 2.
- `review.md` has a *Not evaluated* section. The verdict reads **"GO — N gates not
  evaluated"**, never a clean GO.
- The person signing off accepts each unevaluated gate by name, and that acceptance is
  logged in the tracker.

### 4. Profile staleness and version drift

`architectures/_project.md` carried `updated:` and `featuretale_version:`, but nothing read
either. Every gate takes its commands from this file, so a stale profile quietly corrupts
all of them.

**Shipped:** `scripts/profile-check.sh`. Every stage runs it first and warns on:
- version drift from the installed plugin;
- missing keys added in later versions;
- leftover `{{placeholders}}`;
- manifest, lockfile, test-config or CI changes newer than `updated:`.

The warnings suggest `/flow-setup --refresh`, which migrates the profile.

---

## Planned

### 5. `contract_tests:` in the profile

A list of test files that must exist and pass, checked by `/feature-review`.

Response shapes, real-time event names and internal service-to-service routes are
contracts, and a shipped mobile build can't be patched by a deploy. Today a feature can
remove a response field and pass every gate: the BRD asks for it, the LLD specifies it, the
code matches the LLD, and the checklist only verifies code against the LLD, which is the
document that is wrong.

A diff-based shape checker was considered and rejected. It would need to parse the language
to avoid false Blockers, and it would still miss the quiet cases. For example, remove a
member from an enum used as a field type, and the DTO file doesn't change at all. Catching
the obvious breaks while missing the subtle ones manufactures confidence.

Asserting the serialized shape in an ordinary test catches the enum case, runs inside
`cmd_test`, and needs no new plugin machinery. All it needs is a profile key and a review
check that the listed files exist and ran.

### 6. Act on the do-not-touch list

`/flow-setup` points the profile at the product repo's `CLAUDE.md` for protected code rather
than copying the list. That's right: one source of truth, loaded in every session.

What's missing is the check. `CLAUDE.md` is advice, and featuretale's premise is that gates are
enforced mechanically.

- `/feature-plan` refuses to write a task whose files touch a protected path without
  explicit approval, which is logged.
- `/feature-review` flags any protected path that appears in the diff.
- Optional `agent_rules_file:` in the profile, for repos that keep the list elsewhere.
- Possibly a plugin hook on Edit/Write that blocks protected paths. It would be opt-in per
  repo, because hooks also fire in sessions where no featuretale skill is running.

---

## Deliberately not planned

| Idea | Why not |
| --- | --- |
| Multi-repo features (one feature spanning services) | Touches the tracker format, folder layout, `find-features.sh` and `/feature-status`, which makes it a MAJOR release under this project's semver policy. Coordinating across repos is a *team* cost; a solo developer gets most of the value by running featuretale per repo and linking features through the `ticket:` field. Revisit when more than one person builds a feature at once. |
| A delivery / rollout stage after review | A field like `verified_in: production` is true when written and silent a week later. Deployment state needs a live query, not a doc field, and a field that goes stale gives exactly the false confidence item 3 removes. |
| Required rollback plan, cost budget, observability fields | Not mechanically verifiable, so they'd be templates dressed up as gates. The one check of this kind that works already exists: the checklist verifies that flags have the defaults the LLD specifies, because code can be read. |
| `manual-verified` mode for repos without tests | Would let the agent record its own evidence. The honest answer for such a repo is to give it a test runner, or accept that it sits outside featuretale. |
| Warning when two features plan to touch the same file | Mechanical and cheap (compare impact maps), but worthless until two features are open at once. |

---

## Observations from the first real run

- The generated profile was accurate on every checkable point. It also caught an error in
  the product repo's own `CLAUDE.md`: the documented test command (`npx jest`) dropped a
  Node flag that the real `npm test` script passes. Taking commands from the repo's scripts
  rather than its prose is the right default.
- Feature branches fit a "build and deploy only on `main`" CI setup well. Pushing
  `feature/<slug>` runs no pipeline, and production deploys once, on merge. For a repo
  whose previous habit was committing straight to `main`, the MR flow is the safer one, not
  the more expensive one.
- Commands such as `cmd_lint: "npx eslint <changed files>"` keep a placeholder in a value
  the skills read. Conventions §10 says placeholders must be substituted and
  never run literally.
