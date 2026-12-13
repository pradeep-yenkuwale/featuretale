# Changelog

All notable changes to the featuretale plugin. Versions follow [Semantic Versioning](https://semver.org):
MAJOR for breaking changes to the tracker format, file layout or skill names; MINOR for new
skills or stages; PATCH for prompt and script fixes. Teams can pin a version and upgrade on
purpose.

## [0.6.0] - 2026-12-13

### Added
- UX at both levels, by a senior UX/UI designer (conventions §17).
  - `/feature-ux`: **stage 2, required when a feature has UI**. Reads the BRD, the product
    UX doc and the repo's components, then writes `ux.md` (flows with step counts, screens
    SC-n, every state, exact copy, accessibility, analytics, `UX-n` criteria) and
    self-contained low-fi HTML mockups in `ux/` (one per screen, a state switcher and
    mobile/desktop widths, `index.html` gallery). Features without UI record
    `ux: not_needed` with a name and a reason.
  - `/product-ux`: product level, alongside `/product-cto`: design principles, navigation
    and screen map, key journeys, design-system foundation, content and voice,
    accessibility and localisation, UX risks with usability tests, notes per feature, and
    mockups of the key screens. The design can't be approved until it is done or skipped.
  - `scripts/ux-check.sh`: every screen has its mockup, every listed state is in it,
    mockups load nothing from the network, every UX-n names real screens.
  - `skills/_shared/wireframe-template.html`: the low-fi mockup kit.
- Tracker stage `ux` between `brd` and `hld` (statuses incl. `not_needed`). Older trackers
  read it as `not_needed`, so features in flight are not blocked.
- `ac-coverage.sh` also checks `UX-n` criteria have named tests.
- HLD, LLD (screens → components, UX criterion → test), plan, build, review (checklist
  §2a, reviewer agent) and small-change (UI section) use the UX spec; the review flags UI
  files changed under `ux: not_needed`.
- Profile keys `ui_paths`, `design_system`, `cmd_a11y`; seeds carry UX notes.

### Changed
- Stage numbers in skill descriptions: BRD 1, UX 2, HLD 3, LLD 4, plan 5, build 6, review 7.

### Fixed
- Comment check: an in-place edit of a comment line is no longer reported as "appended";
  a file's header block (usage, licence) is not "long"; the edit hook matches findings
  against the edit itself, not the whole original file Claude Code also passes to it.

## [0.5.0] - 2026-12-13

### Added
- Product level, before any repository exists (conventions §16). Docs live in a product
  home on this machine (`~/featuretale-products/<product>/` by default).
  - `/product-planning`: listens to the founder's idea, interviews in rounds, writes
    `product.md` (problem and evidence, personas, jobs to be done, alternatives, value,
    business model, measurable goals, v1 scope, constraints, risks, assumptions). Every
    claim is tagged founder, research (with a link) or assumption.
  - `/product-design`: use cases and journeys per persona, epics and features, MVP and
    release slices, product-wide needs; after the CTO review, folds in the findings, gets
    approval and writes one feature seed per ready feature.
  - `/product-cto`: the CTO's challenge pass on the design: technical challenges per
    feature, architecture direction, build vs buy, non-functional requirements, spikes,
    effort and risk, decisions for the founder. Never edits the design.
  - `scripts/product.sh`: product home, gated statuses (design needs an approved product;
    approval needs the CTO review and a passing check; reopening marks later docs stale),
    traceability check (persona and goal → use case → feature, slices, dependencies,
    evidence tags), seed status, log.
- `/feature-brd` starts from a feature seed and links back to it; `/feature-close` marks the
  seed done.
- Routing (§12) for product-level requests.

## [0.4.4] - 2026-12-13

### Added
- Edit hook (`hooks/hooks.json`, `scripts/comment-hook.sh`): after every Edit, MultiEdit or
  Write, the comments that edit added are checked against the comment rules, and rule
  breaks go straight back to Claude to fix. It works on plain prompts too, in any git
  repository, not only inside featuretale skills. Turn it off with `comment_hook: off` in
  `_project.md` or `FEATURETALE_COMMENT_HOOK=off`.
- `code-check.sh comments --file <path>`: one file's uncommitted lines against HEAD.
- `comment_hook` profile key (checked by `profile-check.sh`).

## [0.4.3] - 2026-12-11

Comments that follow the rules: a mechanical check, clearer rules, and the rules where code is written.

### Added

- **`code-check.sh comments`**: lists the comments a branch added that break the rules,
  in any language with `//`, `#`, `--` or `/* */` comments: `entry` (on a single enum
  member, map or object entry, or list item), `long` (over 3 lines), `history` ("added
  for", "updated", task ids, dates), `comparison` ("same as above", "sharper reason"),
  `naming` (why a name was chosen), `appended` (stacked on an existing comment instead
  of editing it). The build fixes each one or logs why it stays; the review reports the
  rest (`history`, `appended` Major; the others Minor).
- Comment rules: no comments on single entries (one line above the declaration, or a
  named constant), each comment stands alone, no naming stories, facts about other
  services go in `_service.md`, and the rules win over a file's habit of commenting
  every line.
- A short comment checklist right where code is written in `/feature-build`,
  `/small-change` and `/fix-bug`, and the naming and comment rules in the CLAUDE.md note
  so plain prompts follow them too. `/flow-setup --refresh` offers to update an older note.

## [0.4.2] - 2026-12-11

Service context: a map of each service that skills read first and features keep current.

### Added

- **Service context, `architectures/_service.md`:** a map of the service for people and
  agents, created by `/flow-setup` from the code with evidence on every row. It records
  what the service is responsible for and what it isn't, the APIs, events and jobs it
  exposes and their known consumers, its dependencies (internal or external, sync or
  async, timeout), the data it owns, and its runtime. What the code can't show comes
  from the user or goes under Open questions.
- Kept current in the branch, not after merge: `/feature-build` (finish step),
  `/small-change` and `/fix-bug` update it in the same PR/MR as the code. The review flags
  connections, APIs, events or stores in the diff that it doesn't list (Major).
  `/feature-close` only double-checks.
- Skills read it first and verify a row's evidence before relying on it (the code wins).
  The HLD starts its service interaction map from it; the LLD and small-change take known
  consumers from it for impact maps; fix-bug and the load test use its dependencies.
- `profile-check.sh` warns when `_service.md` is missing, when an evidence path no longer
  exists, or when evidence files changed after its `updated:` date.
- The CLAUDE.md note points normal sessions at `_service.md`.
- Naming: if the profile doesn't record the repo's casing, follow the surrounding code.

## [0.4.1] - 2026-12-11

Readable code: names that say their responsibility, comments that explain purpose and need.

### Added

- **Naming rules** (conventions §13): functions name their job (verb + object), variables
  and object keys name the domain thing (*first name*, *last name*, never *name1*,
  *data*, *obj*, *temp*), positive booleans read as questions, plural collections, units in the
  name, constants named by meaning, names that don't hide side effects, one name per
  concept across the code and the LLD's models, and test names that describe behaviour.
  The rules are about the words in a name; casing follows each language and the repo
  (camelCase, snake_case, PascalCase), and JSON keys and columns keep the existing schema's
  style. `/flow-setup` records the repo's naming and doc-comment conventions.
  Only what the task adds or touches is renamed; an existing public name is a design change.
- **Comment rules** (conventions §13): a comment says what a function or block is for and
  why it's needed, never restates the code, appears only where needed, and is 1–3 lines at
  most. No change history in comments (git and the tracker hold it). Existing comments are
  read and rewritten in place when the change makes them wrong, never appended to.
  Plain language, no filler; `TODO` only with an owner and a tracked reason.
- `/feature-build` applies them while writing and checks the task's diff for them in the
  refactor step; `/small-change` and `/fix-bug` follow the same rules; the LLD names model
  fields and keys by the same rules.
- Review: vague names in new public code, change history in comments, and stale or
  appended comments are Major; restating or over-long comments are Minor.

## [0.4.0] - 2026-12-11

Load testing as an optional stage that reports how the system behaves under load.

### Added

- **`/feature-loadtest`**, an optional stage between build and review. It reads the
  targets and the things to watch from the design (HLD §7 and §3a, LLD §4.0, §2b, §6a),
  interviews for environment, expected load, journeys, test data and external
  dependencies, writes the scenario to `loadtests/<slug>/`, runs a smoke run and then a
  `step`, `spike` or `soak` shape, and writes `loadtest.md`. The behaviour comes first:
  the load curve, knee, saturation, recovery, drift, slowest endpoints, errors,
  server-side signals and the bottleneck with evidence, with the design's hypotheses
  confirmed or refuted. The targets result comes second. Findings become `L<n>` fix tasks
  (back to execution), a `/feature-change`, or are accepted by name.
- **`load-check.sh`**: `host` (is the target allowed), `run` (runs `cmd_loadtest` with
  placeholders and `FT_*` variables, samples `cmd_load_monitor` during the run) and
  `analyze` (k6 CSV, JMeter JTL, vegeta CSV or a generic CSV → per-window p50/p95/p99,
  rps, errors and users; knee, peak throughput, saturation, recovery, drift, capacity
  within targets, slowest endpoints, top errors; PASS / FAIL / NOT-EVALUATED for targets).
- **Safety rules:** targets limited to `loadtest_hosts` (default localhost) unless the
  user confirms a non-production host; external dependencies stubbed or sandboxed; users
  capped at `loadtest_max_users`; smoke first; every run announced and started on a yes.
- **Tracker `loadtest` stage** (optional): `not_started`, `in_progress`, `approved`,
  `changes_requested`, `skipped`, `stale`. Review can't start while it is `in_progress`,
  `changes_requested` or `stale` (override with a reason). A task that changes code after
  sign-off marks it `stale`; design changes upstream mark it stale too. Older trackers
  without the line read it as `not_started`, and the line is added when it is first set.
- Profile keys `cmd_loadtest`, `loadtest_hosts`, `loadtest_max_users`, `cmd_load_monitor`,
  `loadtest_monitor_every`; `/flow-setup` detects existing load-test tools.
- Review: a "Behaviour under load" check (from `loadtest.md`; NOT-EVALUATED when the HLD
  sets performance targets and no load test ran). Status, continue, build and routing
  (conventions §12, §14) know the new stage.

### Fixed

- `profile-check.sh` no longer reports comment lines or Go-template values (docker's
  `{{.Name}}`) as leftover placeholders.

## [0.3.4] - 2026-12-11

Design depth: how services connect, and data and code designed to scale.

### Added

- **HLD service interaction map** (§3a): every connection the feature adds, changes or
  relies on, found in the code first (HTTP/gRPC clients, SDKs, queue and topic producers
  and consumers, webhooks, shared databases, inbound callers), each classified internal
  or external, sync or async, with protocol, purpose, volume, timeout and retry, and
  failure behaviour. A summary (services, external dependencies, new connections, longest
  synchronous chain), a Mermaid graph, and flags for risky shapes: sync chains deeper
  than 3 hops, new external dependencies on the request path, fan-out, shared databases,
  service cycles, calls without a timeout. The NFR table is checked against it.
- **HLD data ownership** (§6): one owner per piece of data, with access patterns, volume
  and growth, retention and how each store scales.
- **LLD domain models and interfaces** (§2b): business objects with the rules that must
  always hold and their owner, the data shapes that cross a boundary with versioning, and
  the interfaces between modules (methods, implementer, callers) following the one-way
  dependency rule.
- **LLD schema designed for scale** (§4.0): access patterns first (queries and writes with
  frequency), an index for each query, growth, retention, what changes at 10×, audit and
  tenancy fields, and backward-compatible migrations (add, migrate, switch, remove later).
- **LLD internal call graph** (§6a): module, class and function calls per main flow, down
  to stores and outbound connections, in the allowed direction.
- Review: unplanned connections, calls without timeouts, queries without an index, and
  cross-module calls that bypass the LLD's interfaces are Major findings.

### Fixed

- The LLD still said AC tests must be "integration or e2e"; it now uses `ac_test_level`
  and the per-stack labels from conventions §10. The LLD test-plan example no longer
  names JavaScript tools.

## [0.3.3] - 2026-12-11

Windows fix for the code-level gates, and support for any tech stack, not just JavaScript.

### Fixed

- **`code-check.sh complexity` reported PASS for real violations on Windows** when
  `complexity_match` was set. Tools on Windows print native paths (`D:\repo\app\src\x.ts`)
  and the script compared them literally with git's `app/src/x.ts`, so no finding was ever
  attributed to a changed file. Paths are now compared with separators normalised and case
  folded. The same bug kept `code-check.sh deps` from ever failing on Windows.
- A complexity command that exits non-zero without naming any changed file (a crash, a
  config error, an unexpected path format) is now NOT-EVALUATED, never PASS.
- The profile template claimed Dart rejects import cycles at compile time. It doesn't;
  Dart repos need a dependency-check tool like other stacks.

### Added

- The coverage gate reads **Cobertura XML** and **JaCoCo XML** as well as lcov, detected
  from the file. That covers Java/Kotlin (JaCoCo), .NET (coverlet), Python
  (`--cov-report=xml`), PHP, Rust, Ruby and Go without converters. JaCoCo's
  package-relative paths are matched to `src/main/java/...` automatically.
- Test files are recognised across stacks: `FooTest.java`, `FooTests.cs`, `MyApp.Tests/`,
  Swift `Tests/`, `FooSpec.scala`, `FooIT.java`, `*_spec.rb`, `androidTest/`, besides the
  existing JS, Python, Go and Dart patterns.
- Conventions §10: where each test framework carries the `AC-n:` label (JUnit
  `@DisplayName`, xUnit `DisplayName`, pytest docstring or `id=`, Go `t.Run`, PHPUnit
  `TestDox`, a first-line comment for XCTest and Rust).
- Profile template: coverage, complexity and circular-dependency examples for Java,
  Kotlin, .NET, Go, Rust, Ruby, PHP, Swift and Dart, marked to verify where the limit lives
  in the tool's own config.
- `/flow-setup`: an unknown or mixed stack gets commands proposed from its build files and
  CI, with evidence, instead of a JavaScript-shaped guess.

### Changed

- `/flow-setup` checks that `cmd_dep_check` can actually fail (ESLint `import/no-cycle`
  passes every cycle unless `import/parsers` is set for TypeScript), with an optional
  throwaway two-file cycle to prove it.
- Conventions §10: `ac-coverage.sh` counts an `AC-n:` id anywhere in a test file,
  comments included; don't write that form in comments.
- The review's debug-output check covers `println`, `System.out`, `fmt.Println`, `dbg!`,
  `var_dump`, `debugPrint` and similar, not only `console.log`.
- The README states stack support explicitly.

## [0.3.2] - 2026-12-11

Code-level quality: reuse, no circular dependencies, and a complexity limit.

### Added

- `scripts/code-check.sh complexity|deps`: runs the profile's complexity and
  circular-dependency commands on the files the branch changed, and reports PASS / FAIL /
  NOT-EVALUATED. A cycle that only involves untouched files is reported as pre-existing.
- Profile keys: `shared_paths` (where constants, helpers and common services live),
  `complexity_max` (default 10; 5 for strict teams), `cmd_complexity`, `complexity_match`,
  `cmd_dep_check`, with examples for ESLint, flake8, gocyclo, madge and import-linter.
  `/flow-setup` detects and verifies them; editor-only tools such as CodeMetrics are
  mapped to the CLI tool for the stack at the same limit. When no tool exists, `/flow-setup` asks once:
  use what's already there, add a dev dependency (only on yes), or leave the gate
  unmeasured.
- Conventions §13: reuse before writing (constants, small functions, services, common
  modules), one-way dependencies (feature → shared, never back; cycles fixed by
  extraction, an interface or an event, not workarounds), complexity above the limit split
  into small reusable functions, and design patterns only where the LLD names them.

### Changed

- The LLD template has a *Reuse and dependencies* section; the plan turns new shared
  pieces into early tasks; the mini-spec has a *Reuse* line.
- `/feature-build` runs a reuse check before writing code, and its refactor step replaces
  magic values with constants, removes duplication, splits functions over
  `complexity_max`, and checks for new cycles. `/small-change` and `/fix-bug` do the same.
- `/feature-review` runs both checks and reviews the diff for reuse: duplicated logic or
  magic values (Major), wrong-direction imports (Major), new cycles (Blocker), unnecessary
  abstraction (Minor).

## [0.3.1] - 2026-12-10

Resuming is safer, test-first leaves evidence, and HLD or LLD can be skipped as a recorded
decision.

### Added

- **Test-first evidence.** Before writing a task's code, the build logs the failing run
  (`<Tn> red: <tests> failing (<reason>)`); small changes log it in the mini-spec, bug
  fixes already record the failing output. `tracker.sh red-check <slug>` reports PASS /
  FAIL / NOT-EVALUATED, `/feature-build` runs it at the end, and the review treats a done
  task with no red evidence as a Major finding. "Not observed" (a test that passed at
  once, or code written before the test) is NOT-EVALUATED with its reason.
- **Skipping a stage.** `tracker.sh set <slug> hld|lld skipped --by <name> --reason "<why>"`
  records that a feature doesn't need its own HLD or LLD. It needs a name and a reason,
  counts as approved for the next gate, survives stale marking, and can be reopened.
  BRD and plan can't be skipped. The next doc absorbs the essentials (*Architecture notes*
  in the LLD, an impact map and per-task interfaces in the plan), and the review checks
  against those or reports NOT-EVALUATED with the skip reason. Asking to skip ("go
  straight to the LLD") is routed to the stage the user wants next.
- **Skip check.** Before a skip is recorded, the model lists signs in the BRD and code that
  the stage is needed (new service, store, integration, auth change, scale targets for an
  HLD; new API, migration, state machine, concurrency for an LLD) and asks; skipping anyway
  records the signs in the reason. Later stages keep checking: when the LLD, plan or a
  build task hits a sign the skip didn't account for, it stops before that part and asks
  (write the stage, record the decision, or accept the risk), and logs the outcome. The
  review flags any sign in the diff with no recorded decision as a Major finding.

- `check-branch.sh --git-state`: reports a merge, rebase, cherry-pick, revert or bisect in
  progress, and unmerged files. Every skill checks it before writing (conventions §4.7).
- `check-branch.sh --merged <branch> [base]`: detects work already merged into the base
  branch, whatever the merge style (merge, squash or fast-forward), by finding its
  featuretale doc on the base branch.
- `/feature-continue` interviews the user (`questions.md`): which work (current branch
  first), switching branches with uncommitted changes, pulling when behind, whether the
  summary matches where they stopped, which of several interrupted tasks to resume, what to
  do with unrelated changes, decisions for blocked tasks, and changes made outside
  featuretale since the last session.

### Changed

- `/feature-continue` stops on an unfinished merge or rebase, points merged work to
  `/feature-close`, re-runs an interrupted review, groups uncommitted changes (task files,
  doc drafts, tracker, other), and is strictly read-only (tracker `get`, `tasks`,
  `validate` only).
- `/feature-build` resume (§3a): detects an interrupted commit step (a task `done` without a
  SHA, or a commit already made) and records or finishes it instead of redoing the task;
  asks which task to resume when several are in progress; keeps unrelated changes out of
  the task's commit.
- Conventions §4.8: an existing stage doc, committed or not, is always the starting point;
  never regenerated or overwritten without a yes.

## [0.3.0] - 2026-12-10

Work picks up where it stopped, even in a new session.

### Added

- `/feature-continue`: finds the feature, small change or bug fix you were on (argument,
  current branch, or a list of unfinished work), works out where it stopped (stage, an
  interrupted `in_progress` task, blocked tasks, uncommitted changes, stale docs, NO-GO
  fixes), shows a short summary, and hands off to the right skill with that context. It
  responds to "continue", "resume" and "where was I".

### Changed

- `/feature-build` resumes an interrupted task instead of skipping it: it keeps the work
  already done, uses the task's logged baseline, finds the step reached from the task's
  tests, and continues from there (§3a). Uncommitted changes in that task's files are no
  longer treated as a dirty tree. Each task's baseline is now logged in the tracker.
- Blocked tasks resume once the decision is given; the decision is logged.
- `/small-change` and `/fix-bug` resume at the first unfinished task or step, keeping
  uncommitted work.
- `/feature-status` points to `/feature-continue` when a task or doc is mid-way.
- Routing (§12): "continue", "resume" and "where was I" go to `/feature-continue`.

## [0.2.0] - 2026-12-10

Claude can now pick the right featuretale skill from a plain request, without a slash
command, and asks before starting it.

### Added

- Automatic routing (conventions §12). Every skill except `/feature-close` can be started
  by Claude when a request matches. Before starting, it checks the repo is set up, reads
  the `auto_invoke` setting, classifies the request (status, continue the current feature,
  change to an approved doc, bug, idea, small change or full feature, with a sizing rule
  for small vs full) and asks one question with the recommended skill, the nearest
  alternative, and "just do it directly". Questions and trivial edits are left alone.
- `auto_invoke: confirm | suggest | off` in `_project.md` (default `confirm`), asked by
  `/flow-setup` and validated by `profile-check.sh`.

### Changed

- Skill descriptions rewritten as triggers: what the skill does, the requests it fits,
  and which skill to use instead for near misses.
- The optional `CLAUDE.md` snippet lists the routing, so it applies in any session.
- A skill started from a request treats what the user already said as the first answers.

## [0.1.0] - 2026-12-10

First public release.

### Skills

- Feature flow: `/feature-idea` (optional brainstorm into `_ideas/<slug>/idea.md`),
  `/feature-brd`, `/feature-hld`, `/feature-lld` (with impact map), `/feature-plan`,
  `/feature-build` (test-first, baseline + regression, one commit per task),
  `/feature-review` (GO / NO-GO via the independent `feature-reviewer` subagent).
- Supporting: `/flow-setup` (project profile), `/feature-status`, `/feature-change`
  (controlled changes to approved docs), `/feature-close`.
- Lighter tracks: `/small-change` (one mini-spec with Contract and Concerns sections for
  API and data changes) and `/fix-bug` (failing `BUG-<id>` test first).

### Gates and scripts

- Stage gating with logged overrides, human approval with self-approval marked, stale
  marking when an approved doc changes.
- `tracker.sh` (the only writer of tracker status), `find-features.sh` (local and remote
  `feature/*` branches), `git-host.sh` (GitHub/GitLab → gh/glab, PR/MR),
  `check-branch.sh` (branch and slug rules).
- `changed-coverage.sh` (changed-line coverage from `git diff` + lcov),
  `ac-coverage.sh` (a named test for every `AC-n`), `profile-check.sh` (profile drift).
- Every gate reports PASS, FAIL or NOT-EVALUATED; a GO with unevaluated gates says so and
  each one is accepted by name.
- Team template overrides via `architectures/_templates/`.
- Fixture repo and script test suite under `tests/`.
