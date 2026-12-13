# featuretale shared conventions

Every featuretale skill reads this file first and follows it. The rules here apply to all
stages. A skill's own SKILL.md adds only what is specific to that stage.

`SCRIPTS` below means `${CLAUDE_PLUGIN_ROOT}/scripts`. Call scripts by their full path,
for example `${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh get <slug>`. They are POSIX sh and
work on macOS, Linux and Git Bash on Windows. If the shell says "permission denied", run
the same command prefixed with `sh `.

## 1. Where things live

| Path (product repo) | Written by | Lives on |
| --- | --- | --- |
| `architectures/_project.md` | `/flow-setup` | base branch |
| `architectures/_service.md` | `/flow-setup`; updated by build, small-change and fix-bug in their branch (§15) | base branch, changed through each feature's PR/MR |
| `architectures/_templates/<name>.md` | the team (optional) | base branch |
| `architectures/_ideas/<slug>/idea.md` | `/feature-idea` (optional) | current branch; `/feature-brd` moves it to `<slug>/idea.md` |
| `architectures/<slug>/brd.md, hld.md, lld.md, plan.md, review.md` | stage skills | `feature/<slug>` until merge |
| `architectures/<slug>/ux.md`, `architectures/<slug>/ux/*.html` | `/feature-ux` (features with UI) | `feature/<slug>` until merge |
| `architectures/<slug>/tracker.md` | `tracker.sh` only | `feature/<slug>` until merge |
| `architectures/<slug>/loadtest.md`, `loadtests/<slug>/` | `/feature-loadtest` (optional) | `feature/<slug>`; raw results in `loadtests/<slug>/results/` are not committed |
| `architectures/small-changes/<slug>/mini-spec.md` | `/small-change` | `feature/<slug>` |
| `architectures/bugfixes/<id>-<slug>/bugfix.md` | `/fix-bug` | `bugfix/<id>-<slug>` |

Product-level docs (`/product-planning`, `/product-design`, `/product-cto`) live outside any
repository, in the product home on this machine; see §16.

**Template override.** Before filling a skill's `template.md`, check for
`architectures/_templates/<file>` in the product repo (for example `_templates/brd.md`,
`_templates/hld.md`, `_templates/lld.md`, `_templates/plan.md`, `_templates/review.md`,
`_templates/mini-spec.md`, `_templates/bugfix.md`, `_templates/idea.md`, `_templates/loadtest.md`, `_templates/ux.md`, `_templates/_service.md`). If it exists, use it instead of the
plugin template. Keep the featuretale-required sections (Assumptions, Open questions,
AI suggestions) even if the team template leaves them out.

## 2. Feature slug

- Kebab-case, 3–5 words, no ticket number: `one-to-one-voice-calling`.
- `/feature-brd` (or `/small-change`) proposes the slug and the user confirms it.
  After that it never changes: the folder, the branch and the tracker all depend on it.
  Check it with `SCRIPTS/check-branch.sh --slug <slug>`.
- Later skills take the slug as their argument. **With no argument**, run
  `SCRIPTS/find-features.sh` and ask the user to pick from the list. If the current
  branch is `feature/<slug>`, offer that slug first.
- Ticket ids go in the tracker's `ticket:` field, never in the slug.

## 3. tracker.md

- YAML front matter (one line per stage) + a Tasks table + a Decisions & changes log.
- **Never edit tracker.md by hand, not even with Edit or Write.** Every change goes through
  `SCRIPTS/tracker.sh`:
  - `tracker.sh init <slug> --owner <name> [--ticket <id>]`
  - `tracker.sh get <slug> [field]`: `current_stage`, `<stage>` (its status), `<stage>.<key>`
  - `tracker.sh set <slug> <stage> <status> [--by <name>] [--self] [--owner <name>] [--override "<reason>"]`
  - `tracker.sh task <slug> <id> <status> [--title <t>] [--owner <o>] [--commit <sha>] [--reason <r>]`
  - `tracker.sh tasks <slug> [--status <s>]`
  - `tracker.sh log <slug> "<message>"`
  - `tracker.sh stale <slug> --from <stage>`
  - `tracker.sh close <slug> --by <name>`
  - `tracker.sh validate <slug>`
- Run `tracker.sh validate <slug>` at the end of every skill run that changed the tracker.
  If it fails, report the error and fix the cause through `tracker.sh`.
- Stage statuses: `not_started → draft → in_review → approved`, plus `changes_requested`
  and `stale`. Execution: `not_started → in_progress → done`. Review: `in_progress`, then
  `approved` (GO) or `changes_requested` (NO-GO).
- `ux` stage, between brd and hld: required when the feature has UI. Statuses as other
  stages, plus `not_needed` (no UI: needs a name and a reason, counts as approved). HLD
  can't start until it is `approved` or `not_needed`. Older trackers without the line read
  it as `not_needed`; tracker.sh adds the line when it is first set.
- Optional `loadtest` stage, between execution and review: `not_started` (default, fine to
  leave), `in_progress`, `approved` (behaviour signed off by a person), `changes_requested`
  (fix tasks; execution goes back to `in_progress`), `skipped` (with name and reason),
  `stale` (code or design changed after sign-off). Review can't start while it is
  `in_progress`, `changes_requested` or `stale`. Older trackers without the line read it as
  `not_started`; tracker.sh adds the line when it is first set.
- Task statuses: `todo → in_progress → done`, plus `blocked` with a reason.
- `tracker.sh` exit codes: `0` ok, `1` usage error, `2` gate rejected, `3` invalid tracker.

## 4. Gating rules

1. **Project profile.** Every skill except `/flow-setup` needs `architectures/_project.md`.
   If it is missing, say so and ask the user to run `/flow-setup` first. Stop.
   If it exists, run `SCRIPTS/profile-check.sh`. Show any `WARN:` lines to the user (stale
   commands, version drift, missing keys) and suggest `/flow-setup --refresh`. Warnings
   don't block the stage, but a missing key means the gate that needs it reports
   NOT-EVALUATED (§11).
   Then read `architectures/_service.md` if it exists (§15). Missing → say once that
   `/flow-setup --refresh` creates it, and continue by reading the code.
2. **Previous stage.** A stage starts only when the stage before it is `approved` (the HLD
   needs `ux` approved or `not_needed`)
   (execution needs plan `approved`; review needs execution `done`; the optional load test
   needs execution `done`). Check with
   `tracker.sh get <slug>`. If it is not, say exactly what is missing and stop.
3. **Override.** The developer may type `override` to continue anyway. Ask for a one-line
   reason, then pass it as `--override "<reason>"` on the next `tracker.sh set`. tracker.sh
   writes the override to the log. Never override on your own initiative.
4. **Stale.** If the stage you are about to run, or one it depends on, is `stale`, tell the
   user which upstream doc changed (from the tracker log) and that the stale stage must be
   re-confirmed first.
5. **Approved docs are read-only.** Once a stage is `approved`, do not edit its doc. Changes
   go through `/feature-change <slug>`, which reopens the stage and marks later ones stale.
6. **Branch.** Feature docs and code live on `feature/<slug>`. If the current branch is
   different, offer to switch (`git switch feature/<slug>`), only after a yes and never
   with uncommitted changes (`SCRIPTS/check-branch.sh --clean`).
7. **Git state.** Before a skill writes anything (docs, code, commits, branch switches),
   run `SCRIPTS/check-branch.sh --git-state`. If a merge, rebase, cherry-pick, revert or
   bisect is in progress, or files are unmerged, stop and tell the user to finish or abort
   it. Never write on top of it.
8. **Resuming a draft.** If a stage doc (`brd.md`, `ux.md` and its mockups, `hld.md`, `lld.md`, `plan.md`,
   `review.md`, `mini-spec.md`, `bugfix.md`) already exists, committed or not, it is the
   starting point: show what it already covers and continue from it. Never regenerate it
   from scratch or overwrite uncommitted edits without an explicit yes.
9. **Skipping a stage.** A person may decide a feature doesn't need its own HLD or LLD
   (e.g. one module, no new components, the design fits in the next doc). This is a
   recorded decision, not an override:
   - **Skippable:** `hld` and `lld` only. `brd` holds the acceptance criteria every test and
     review depends on (no BRD → use `/small-change`). `plan` holds the tasks the build
     runs (it can be short). `execution` and `review` are never skipped.
   - **Ask first.** When the user says "skip the HLD", "go straight to the LLD", "no design
     needed", or starts a later stage while an earlier one isn't approved, offer the
     choice: **skip** (recorded), **write it** (normal flow), or **override** (one-off,
     the stage stays open). Ask why and who decides (the stage owner: tech lead for the
     HLD, developer with tech-lead review for the LLD).
   - **Check before skipping.** Read the BRD (and the HLD, for an LLD skip) and the code it
     touches, and look for the signs below. List every sign found with its evidence (story
     or AC id, file) and ask: skip anyway, or write the stage. Highlight; never refuse.

     | Skipping | Signs the stage is needed |
     | --- | --- |
     | `hld` | a new service, data store, queue or topic; a new external integration; another team involved; auth, PII or permission changes; performance or scale targets in the KPIs or ACs; new infrastructure or deployment changes; changes across several services |
     | `lld` | a new or changed public API; a schema change or migration; a state machine or status transitions; concurrency, retries or idempotency; changes across several modules; a new error-handling contract |

     Skipped anyway → put the signs in the reason: `--reason "<why>. Despite: <sign> (<evidence>), ..."`.
   - **Record:** `tracker.sh set <slug> <stage> skipped --by "<name>" --reason "<why>"`
     (`--self` if that person is the one running the flow). It needs a name and a reason,
     counts as approved for the next gate, advances `current_stage`, and is logged. To skip
     both, skip `hld` then `lld`. An approved stage can't be skipped: use `/feature-change`.
   - **The next doc absorbs the essentials.** HLD skipped → `lld.md` starts with a short
     *Architecture notes* section: components touched, data flow, integrations, security
     and observability decisions. LLD skipped → `plan.md` adds the impact map and, per
     task, the exact interfaces it changes (API shape, schema, error cases). Both skipped →
     `plan.md` carries both.
   - **Keep checking.** Every later stage (LLD, plan, build, review) re-checks the same
     signs against what it is actually doing. When one appears that the skip didn't
     account for (e.g. a build task needs a new table, or an event another service
     consumes), **stop before writing that part** and highlight it: "This feature skipped
     the HLD, but T4 adds <sign>. That is an HLD-level decision." Offer: **write the stage
     now** (reopen it through `/feature-change`), **record the decision** in the absorbing
     section (*Architecture notes* or the plan's design notes), or **continue** as an
     accepted risk. Log the outcome either way:
     `tracker.sh log <slug> "skip-check: <stage> skipped, but <task or doc> needs <sign>; decision: <write it | recorded in notes | accepted risk> by <name>"`.
   - **Review:** checks that compare against a skipped doc use the section that absorbed
     it. Where nothing covers them, they are NOT-EVALUATED with "HLD skipped: <reason>"
     (§11), never PASS.
   - **Un-skip:** `tracker.sh set <slug> <stage> draft` reopens it any time. If later stages
     are already approved, do it through `/feature-change` so they're marked stale.

## 5. Interview protocol (every stage)

1. **Read before asking.** Load the earlier stage docs, `_project.md` and the relevant code
   first. Never ask something the repo or the earlier docs already answer. Tell the user
   what you found instead ("From hld.md: WebSocket signalling, Redis for call state").
2. **Ask in rounds.** Ask up to 4 questions per round, each with 2–4 suggested answers,
   most important first. Required questions (★ in the skill's `questions.md`) come first.
   Use the structured question tool when available (AskUserQuestion in Claude Code);
   otherwise ask in plain text. Stop when every required field is filled. A stage should
   take 3 rounds at most.
3. **Skip.** Non-★ questions can be answered "skip".
4. **Show assumptions.** Anything the user did not answer goes into the doc's
   **Assumptions** list (for the user to confirm) or **Open questions** (for the owner).
   Never write an unanswered field as fact. Never invent requirements, numbers, names,
   vendors or dates.
5. **Draft, then confirm.** Write the draft, show a short summary (5–10 lines), then ask
   for approval or changes.
6. **One owner per stage.** If the person running the skill is not the decision owner
   (BRD: product owner; HLD: tech lead; LLD: developer with tech-lead review), ask for the
   owner's name, record it with `--owner`, and put questions only the owner can answer
   under Open questions addressed to them.

## 6. AI suggestions (every stage)

After drafting, add an **AI suggestions** section at the end of the doc with 3–7 concrete
ideas for improving the feature. Use this table:

| # | Suggestion | Type | Cost | Decision |
| --- | --- | --- | --- | --- |
| S1 | Add a "missed call" push notification story | scope | S | accept |

- **Type:** one of `scope`, `quality`, `risk`, `security`, `performance`, `ux`,
  `observability`, `simplification`, `process`.
- **Cost:** `S` (hours), `M` (a day or two), `L` (more).
- **Decision:** ask the user to mark each one `accept`, `reject` or `later`. Leave the column
  `pending` until they answer. Never decide for them.
- Fold every `accept` into the body of the doc before asking for approval. `later` items
  stay in the table as follow-ups.
- What each stage looks for is listed in that stage's SKILL.md.

## 7. Approval and hand-off

1. Ask exactly: **"Approve this <stage> as final? (yes / changes)"**.
2. A person approves. The agent never approves its own work and never answers this
   question itself. Record the approver's name with `--by "<name>"`.
3. If the approver is also the author (a solo developer acting as owner), add `--self`.
4. On "changes": apply them, re-summarise, ask again. Keep the stage `in_review` meanwhile.
5. After approval: `tracker.sh set <slug> <stage> approved --by "<name>"`, then
   `tracker.sh validate <slug>`, then commit the stage doc and tracker together on the
   feature branch (`docs(<slug>): <stage> approved`), then name the next command.
6. Approval in chat is recorded, not verified. The PR/MR approval stays the binding
   sign-off.

## 8. Git host wording

Run `SCRIPTS/git-host.sh info` once per skill run. Say **PR** and use `gh` on GitHub;
say **MR** and use `glab` on GitLab. Use the `base` value as the default base branch.
featuretale never pushes, and never opens a PR/MR by itself: it prints the command
(`git-host.sh pr-command`) and the developer runs it.

## 9. Commits

- Stage docs: `docs(<slug>): <stage> <draft|approved>` (doc + tracker in one commit).
- Build tasks: `feat(<slug>): <task-id> <title>` (code + tests + tracker update in one
  commit, so tracker.md rarely conflicts between developers).
- Review fixes: `fix(<slug>): <task-id> <title>`.
- Bug fixes: `fix(<id>): <title>`.
- If `_project.md` defines a different commit convention, use that.
- Never `git push`, never force anything, never rewrite history, never skip hooks.

## 10. Tests and coverage

- Commands come from `_project.md` (`cmd_test`, `cmd_test_file`, `cmd_lint`,
  `cmd_coverage`). Never guess them; if missing, ask and offer to update `_project.md`.
- Placeholders in commands (`<path>`, `<files>`) must be substituted with real paths before
  running. Never run a command with a literal `<...>` in it.
- Every BRD acceptance criterion gets at least one test whose name starts with its id, for
  example `AC-3: missed call shows notification`. Where the framework's test names can't
  hold that text, put it where the framework shows a readable name or description:

  | Stack | Where `AC-3: ...` goes |
  | --- | --- |
  | JS/TS (jest, vitest, mocha), Dart/Flutter, Kotest, RSpec, Jasmine | the test title: `it('AC-3: ...')`, `test('AC-3: ...')` |
  | Go | a subtest name: `t.Run("AC-3: ...", ...)` |
  | Python (pytest, unittest) | the docstring: `"""AC-3: ..."""`, or `pytest.param(..., id="AC-3: ...")` |
  | Java/Kotlin (JUnit 5) | `@DisplayName("AC-3: ...")` |
  | C# | `[Fact(DisplayName = "AC-3: ...")]` (xUnit), `[Test(Description = "AC-3: ...")]` (NUnit) |
  | PHP (PHPUnit) | `#[TestDox('AC-3: ...')]` |
  | Swift (XCTest), Rust, others without display names | a comment on the test's first line: `// AC-3: ...` |

  The method or function name can still follow the language's style (`test_ac3_...`,
  `ac3ShowsNotification`). Whichever form is used, **at the level `ac_test_level` in
  `_project.md` sets** (`e2e`, `integration` or `unit-mocked`). That level is a per-repo
  fact `/flow-setup` establishes from the repo, not a choice made per feature. If the key
  is missing, the AC gate reports NOT-EVALUATED with "no ac_test_level in profile".
- Check AC tests with `SCRIPTS/ac-coverage.sh <brd.md|mini-spec.md>` (bug fixes:
  `--bug <id>`). It proves the named tests exist; the test run proves they pass. It finds
  the id anywhere in a test file, comments included, so don't write the literal `AC-n:`
  form in comments or examples, except as the test's own label (the comment form in the
  table above); it would count as a test that doesn't exist.
- **Red evidence (test first).** When a task's new tests are run before the code exists,
  record the failing run before writing the code: features
  `tracker.sh log <slug> "<Tn> red: <tests> failing (<short reason>)"`, small changes a
  `<Tn> red: ...` line in the mini-spec Log, bug fixes the failing output in `bugfix.md`.
  The reason must be the missing behaviour (e.g. "404, no handler"), not a typo or an
  import error. If a new test passes at once, or the code was written before the test
  (e.g. a resumed task), log `<Tn> red: not observed (<why>)`. Never write a red line
  for a run that didn't happen. `SCRIPTS/tracker.sh red-check <slug>` reports PASS (every
  done task has a red line), FAIL (one is missing) or NOT-EVALUATED (only "not observed"
  lines, or no done tasks).
- Check changed-line coverage with `SCRIPTS/changed-coverage.sh` after running
  `cmd_coverage`. It reads `coverage_detail` (lcov, Cobertura XML or JaCoCo XML) and `gate_changed_line_coverage` from
  the profile. Never estimate coverage by reading code or from per-file totals.
- Coverage gates come from `_project.md` (`gate_ac_tested`, `gate_changed_line_coverage`).
  Defaults: 100% of AC tested, ≥ 90% line coverage on changed code.
- Never edit or delete an existing test just to make it pass without asking the developer.

## 11. Check results: PASS, FAIL, NOT-EVALUATED

Every mechanical check has exactly three outcomes, and they are never merged:

| Result | Meaning |
| --- | --- |
| **PASS** | The check ran against real evidence and met its threshold. |
| **FAIL** | The check ran and did not meet its threshold. |
| **NOT-EVALUATED** | The check could not run: no evidence source, missing profile key, the doc it compares against defines nothing (e.g. the HLD names no metrics, so "observability matches the HLD" can't be checked), or the tool can't produce the data. Always with a one-line reason. |

- A check that cannot fail is NOT-EVALUATED, not PASS. Silence must never read as approval.
- The scripts print `result=PASS|FAIL|NOT-EVALUATED` and exit `0`, `1` or `2`. Copy that
  result; don't reinterpret it.
- FAIL on a gate is a Blocker. NOT-EVALUATED is not a Blocker, but it is listed with its
  reason in `review.md` and in the verdict line, and the person signing off must
  acknowledge each one by name (§7). The acknowledgement is logged in the tracker.

## 12. Started automatically: routing a plain request

Claude may start any featuretale skill except `/feature-close` when a request matches its
description. If the user typed the command, skip this section. Otherwise, before the
skill's own steps:

1. **Repo check.** The product-level skills (`/product-planning`, `/product-design`,
   `/product-cto`) skip this check: they work outside any repository (§16). For the others:
   no `architectures/_project.md` → featuretale is not set up here. Don't
   run the skill; handle the request normally without featuretale. If the request is
   feature-, change- or bug-sized, add one line, once per session: "featuretale isn't set
   up in this repo; `/flow-setup` enables it." (`/flow-setup` itself is the exception: it
   runs when the user asked to set featuretale up.)
2. **Mode.** Read `auto_invoke` from `_project.md` (missing or empty = `confirm`).
   - `off`: don't run the skill; handle the request normally.
   - `suggest`: say in one line which command fits and why, then stop and let the user
     type it or tell you to go ahead without it.
   - `confirm`: continue with steps 3–5.
3. **Leave alone** (no featuretale, no question): questions and explanations, reading or
   searching code, trivial edits (typos, renames, formatting, comments, a config value, a
   dependency bump), throwaway scripts, docs-only edits, and anything the user said to "just
   do".
4. **Classify,** in this order:

   | Situation | Skill |
   | --- | --- |
   | Status questions ("where are we", "what's next", "what's blocked") | `/feature-status` (no question asked) |
   | "Continue", "resume", "where was I", "next step", or carrying on with work in progress | `/feature-continue`; it finds the work and where it stopped, then hands off |
   | A specific next action on the current feature ("implement T3", "write the LLD") | that stage's skill directly |
   | "Load test", "stress test", "how many users can it handle", "will it hold at peak", performance or capacity of a built feature | `/feature-loadtest` |
   | "Skip the HLD", "go straight to the LLD", "no design needed" | the stage the user wants next; it records the skip (§4.9) |
   | The request changes something an approved doc defines (a requirement, an API, a schema, the plan) | `/feature-change` |
   | Existing behaviour is wrong compared with what was intended or documented: error, crash, regression, stack trace | `/fix-bug` |
   | Screens, UI, UX, wireframes, mockups or flows for a feature whose BRD is approved | `/feature-ux` |
   | The UX, navigation, key screens or design system of a planned product | `/product-ux` |
   | A whole new product or startup: "I want to build an app for...", "my startup idea", "plan a product" | `/product-planning` |
   | Splitting a planned product into use cases, features, an MVP or releases | `/product-design` |
   | Technical feasibility, architecture or build-vs-buy for a planned product; "a CTO view" | `/product-cto` |
   | Undecided: "what if", "how could we", "options for" (one feature of an existing product) | `/feature-idea` |
   | New or different behaviour, sized below | `/small-change` or `/feature-brd` |

   **Sizing a change.** `/feature-brd` if any is true: it needs a new service or data store;
   another team must change something; it adds a user-facing capability across several
   screens or APIs; product decisions are still open (who it's for, KPIs, scope); it will
   take more than about 3 days. Otherwise `/small-change`. An idea in
   `architectures/_ideas/` that matches the request → `/feature-brd` with that slug.
   **Bug or change?** "It should already do this" → bug. "It should start doing this" →
   change.

   This classification wins over the skill that happened to start. If it points to a
   different skill, offer that one instead (and load it on yes). If the request belongs in
   "leave alone", drop the skill and handle the request normally.

5. **Confirm** with one question (AskUserQuestion when available). Restate the request in
   one line, name the track and the reason, and offer:
   - the chosen skill (marked Recommended),
   - the nearest alternative when the call was close (e.g. `/small-change` vs
     `/feature-brd`),
   - **"Just do it directly (no featuretale)"**.

   Example: *"Add `PATCH /users/:id/status` so admins can deactivate users. This looks like
   a small change: one endpoint in an existing service, no new store. Run it through
   `/small-change`?"*

   On "directly", handle the request normally and don't offer featuretale again for the
   same request this session.

6. **Carry the request forward.** Treat what the user already said as answers: the
   description seeds the slug and the first interview round, a stack trace or error is
   the bug symptom, a ticket key is the ticket id. Ask only what's still missing.

Starting automatically never skips a gate, an approval or a branch confirmation. The
skill then runs exactly as if the user had typed it.

## 13. Code level: reuse, dependencies and complexity

Applies whenever code is designed (LLD, mini-spec) or written (build, small change, bug
fix), and the review checks it.

**Reuse before writing.** Before adding anything, search `shared_paths` from `_project.md`
and the rest of the codebase (Grep for names, literals and similar logic), and reuse or
extend what exists:

| Level | Rule |
| --- | --- |
| Constants | No magic strings or numbers in logic: statuses, event and queue names, error codes, config keys, limits, roles, routes. Use the existing constant or enum; if there is none, add one in the repo's constants location, never a local copy. A literal used twice becomes a constant. |
| Small functions | Formatting, validation, parsing, mapping, date/ID/money handling: use the existing helper, or extend it. Logic written twice in the same feature is extracted once. |
| Services | One owner per responsibility. If a service already does it (sending notifications, auth checks, payments, auditing), call it; don't reimplement it in the new module. |
| Common modules | Code two or more modules need goes into a shared module (one of `shared_paths`) that depends on nothing feature-specific, not into one feature module that the others import. |

**Dependency direction.** Imports point one way: feature modules → shared/common, never
shared → feature, and never two modules importing each other. A cycle is a design problem:
fix it by extracting the shared part into a common module, depending on an interface or an
event instead, or moving the responsibility. Don't hide it with lazy imports, `require`
inside functions or framework workarounds (e.g. NestJS `forwardRef`) unless the LLD records
why. `SCRIPTS/code-check.sh deps` runs `cmd_dep_check`: a cycle through a changed file is
FAIL.

**Complexity.** No function, method or block above `complexity_max` from `_project.md`
(default 10; strict teams use 5). Measured by `SCRIPTS/code-check.sh complexity` with
`cmd_complexity`. When a function is over the limit, split it into small, well-named
functions, reusing existing helpers first, with early returns instead of nested branches,
and a lookup table or polymorphism instead of long `if`/`switch` chains. Each new
function does one thing and is reused wherever the same logic appears. Without a tool, keep
functions small anyway, but report the gate as NOT-EVALUATED (§11); never estimate a score.

**Names say what a thing is responsible for.** The code should read without comments.
The rules are about the *words* in a name; the *casing* comes from the language and the
repo (recorded under "Conventions found in the code" in `_project.md`; if it isn't
recorded there, follow the casing of the surrounding code and the files next to it). The examples
below are written as plain words; write them in the repo's style:

| Words | camelCase (JS/TS, Java, Kotlin, Dart, Swift) | snake_case (Python, Ruby, Rust, PHP vars, SQL) | PascalCase (C# methods, Go exported) |
| --- | --- | --- | --- |
| first name | `firstName` | `first_name` | `FirstName` |
| get first name | `getFirstName` | `get_first_name` | `GetFirstName` |
| deactivate user | `deactivateUser` | `deactivate_user` | `DeactivateUser` |
| is active | `isActive` | `is_active` (Ruby: `active?`) | `IsActive` |

Each language's own rules still apply on top: Python classes are `UserProfile` while its
functions are `get_first_name`; unexported Go names are `firstName`, and Go getters drop
"get" (`FirstName()`); C# private fields may
be `_firstName`. Constants follow the language too (`MAX_LOGIN_ATTEMPTS`, `MaxLoginAttempts` in C#/Go,
`kMaxLoginAttempts` where that's the style). Database columns, JSON keys, event names and
file names keep whatever convention the existing schema, API or folder already uses.

- Functions and methods: a verb and its object, naming the job (*deactivate user*,
  *calculate refund amount*, *find active sessions by user*), not *handle*, *process*,
  *do work*, *helper* or *util* on their own.
- Variables, fields, parameters, object keys, columns: the domain thing they hold
  (*first name*, *last name*, *refund amount*, *retry delay ms*), never *name1*/*name2*,
  *data*, *obj*, *temp*, *val*, *res2*, *flag*. Booleans read as a question (*is active*,
  *has payment method*, *can retry*); collections are plural (*active users*); units go
  in the name when the type doesn't carry them (*timeout ms*, *size bytes*).
- The same concept keeps the same name everywhere: reuse the names in the code and the
  LLD's models (§2b) (don't call it *user id* in one place and *uid* or *owner id* in
  another). Use the repo's common abbreviations (*id*, *url*, *dto*); invent no new ones.
  Short loop indexes (`i`, `j`) are fine in a few-line loop.
- Names don't lie: a *get…*, *find…* or *is…* function has no side effects; a function
  that writes, sends or deletes says so (*save draft*, *send invite*). If a function does
  two jobs, split it rather than naming it *validate and save*.
- Positive booleans (*is enabled*, not *is not disabled*); no type in the name (*users*,
  not *user list* or *arr users*), unless the language's own style asks for it.
- Constants name their meaning, not their value: *max login attempts*, not *five* or
  *limit 5*.
- Test names describe the behaviour they prove (`returns 404 when the user does not
  exist`), keeping the `AC-n:` / `BUG-<id>:` label (§10).
- Rename only what the task adds or touches. Renaming an existing public name (API field,
  exported function, column) is a design change: ask first (see "Design changes" below).

**Comments explain purpose and need, not history.**

- **What and why, not how.** A comment says what a function or block is for and why it is
  needed: the business rule, constraint, edge case or non-obvious decision behind it. It
  never restates the code (`// set status to active`, `// loop over users`).
- **Only where needed, short.** At most one comment per function or block, 1 line normally
  and **3 lines at most**. Public functions and non-obvious blocks get one; obvious code
  (a key in an object, an assignment, a simple getter, a guard clause) gets none: a clear
  name does that job. If a block needs more than 3 lines to explain, split it into
  well-named functions instead. Doc-comment formats (JSDoc, docstrings, KDoc, XML docs)
  follow the repo; their description stays within 3 lines, and `@param`/`@returns` tags
  are added only where the repo's convention uses them.
- **No change history.** No "added for T3", "updated by", "changed from X to Y", "fix for
  BUG-12", "new:", dates or ticket references as history. That belongs in git, the
  commit message and the tracker. A ticket id is fine only when it explains why the code
  exists (e.g. a documented workaround for an external bug).
- **Existing comments are edited, not appended to.** Before changing a block, read its
  comment. If the change makes it inaccurate, rewrite it to describe what the block does
  now, within the same limit; never add a second comment or an "Update:" line below it.
  If it is still accurate, leave it as is. Delete comments the change made wrong or
  obsolete, and never leave commented-out code.
- **Worth a comment:** a workaround (with the reason and, if there is one, the link), a
  business rule that isn't visible in the code, a deliberate choice that looks wrong
  (ordering, an empty catch, a retry count), units or formats an API expects, and
  concurrency or security assumptions.
- **Plain and in the repo's language and style.** No filler ("This function is used
  to…"), no AI-sounding narration, no emojis, and the repo's comment syntax and tone.
- **`TODO` only with an owner and a tracked reason** (`TODO(T7): …` or a ticket), never
  as a note to self; the review flags any other.
- Generated code, vendored and third-party files are left alone.
- **No comments on single entries.** An enum member, a key in an object or map, a list
  item, a config entry or a single assignment gets no comment of its own. If the entries
  share a reason, write one line above the whole declaration; if one value needs
  explaining, give it a named constant (`NO_SOUND = ''`) instead of a comment. A `case` or
  `if` branch may have one line when it carries a rule the code can't show.
- **Each comment stands alone.** No "same as above", "same marker, sharper reason",
  "unlike X", "like the one before": a reader may see only this comment.
- **No naming stories.** Don't explain why a name was chosen ("named X to sit beside Y");
  the name has to speak for itself.
- **Facts about other services go in `_service.md`,** not in code comments: who publishes or
  consumes an event, which service or policy owns a rule (§15). A comment may still say
  what this code must do because of it, in one line.
- **The rules beat the file's habit.** If the surrounding code comments every line or
  every entry, don't copy it: new and changed code follows these rules. Existing comments
  on lines the task doesn't change stay as they are; log the over-commenting as a
  suggestion, don't rewrite it.
- **Checked.** `SCRIPTS/code-check.sh comments` lists the comments a branch added that
  break these rules (entry, long, history, comparison, naming, appended). Each item is
  fixed, or kept with a one-line reason in the tracker log
  (`tracker.sh log <slug> "comment kept: <file:line> (<why>)"`).
- **Checked at every edit.** The plugin's edit hook (`SCRIPTS/comment-hook.sh`) runs the
  same check on each file Claude edits, in any git repository, and sends rule breaks
  straight back. Fix them before moving on; if one must stay, tell the user why. Turn it
  off with `comment_hook: off` in `_project.md` or `FEATURETALE_COMMENT_HOOK=off`.

**Design patterns: only when the problem has the shape.** Follow the patterns the repo
already uses (recorded in `_project.md`). Introduce a new one (adapter for an external
integration, strategy for interchangeable rules, factory, repository...) only when the LLD
names it with a one-line reason. No speculative abstractions: build what the acceptance
criteria need.

**Design changes.** A new shared module, a new pattern, or moving code between modules that
the LLD didn't plan is a design decision: highlight it and ask before doing it (§4.5), and
log the decision.

## 14. Load tests: behaviour first, safely

`/feature-loadtest` is optional and runs after execution is `done`. It describes how the
system behaves under load before it judges it:

- **Behaviour is the result.** Latency (p50/p95/p99), throughput and errors per time window
  as load rises and falls; the knee (latency starts to climb), saturation (throughput stops
  growing), recovery after the load drops, drift over a long run, and the first resource to
  run out, with evidence. Targets from HLD §7 are checked second:
  `SCRIPTS/load-check.sh analyze` prints `result=PASS|FAIL|NOT-EVALUATED` for the targets,
  with `capacity_within_targets` (the highest load that met them). No targets →
  NOT-EVALUATED, and the behaviour is still reported.
- **Measured, never estimated.** Numbers come from `load-check.sh analyze` on per-request
  results; server-side signals from `cmd_load_monitor`, logs or the user's dashboards. A
  number nobody measured is not written down.
- **Safe by default.** Targets must be in `loadtest_hosts` (default: localhost) or confirmed
  by the user as not production; external dependencies are stubbed or sandboxed, never
  loaded; users are capped at `loadtest_max_users`; a smoke run comes first; each run is
  announced and started on a yes.
- **Changes after sign-off.** A task that changes code after the load test is `approved`
  marks it `stale`. Re-run it, or re-confirm with a logged reason.

## 15. Service context: `_service.md`

`architectures/_service.md` is the map of this service: what it is responsible for (and
what it isn't), the APIs, events and jobs it exposes and who consumes them, what it depends
on (internal or external, sync or async, timeout), the data it owns, and its runtime. Every
row cites its evidence (`file:line`).

- **Read it first, verify before relying.** Skills read it at the start to know where to
  look. Before a decision depends on a row (a consumer, a timeout, an owner), open its
  evidence. If the code differs, **the code wins**: say so, and fix the row in the same
  change. It is a map, not a substitute for reading the code the task touches.
- **Kept current in the branch, not after merge.** Whoever adds, changes or removes an
  exposed API or event, a dependency, or a store updates `_service.md` in the same branch,
  so it is reviewed in the same PR/MR and lands with the code:
  `/feature-build` in its finish step, `/small-change` and `/fix-bug` in their last task.
  Commit `docs(<slug>): update service context`, and set `updated:` to today.
- **Review checks it.** A connection, API, event or store in the diff that `_service.md`
  doesn't list is a Major finding ("service context not updated").
- **Facts only.** Evidence on every row; what the code can't show (consumers in other repos,
  responsibilities) comes from a person or goes under *Open questions*. Never secrets or
  config values, only names. One row per item, sorted by name, under ~150 lines.
- **Drift.** `profile-check.sh` warns when it is missing, when an evidence path no longer
  exists, or when evidence files changed after `updated:`. Suggest `/flow-setup --refresh`;
  don't block.
- **Other repos.** It describes this repo only. Consumers or dependencies that live in other
  repos and can't be seen from here stay under *Open questions* until a person confirms them.

## 16. Product level: before there are repositories

A product is planned before it has repos, so the product-level docs live on this machine,
in the product home (`SCRIPTS/product.sh home`; default `~/featuretale-products`), one
folder per product:

| File | Written by |
| --- | --- |
| `product.md` | `/product-planning`: problem, personas (P), goals (G), scope, constraints, risks, assumptions |
| `product-design.md` | `/product-design`: use cases (UC), journeys, features (F), slices, services |
| `cto-review.md` | `/product-cto`: challenges (T), architecture direction, build vs buy, NFRs, spikes (SP) |
| `ux-design.md`, `ux/*.html` | `/product-ux`: principles, navigation, key screens (SC), journeys, design-system foundation |
| `features/F<n>-<slug>.md` | `/product-design` on approval: one seed per ready feature |
| `log.md` | `product.sh` only: every status change |

1. **Order.** `/product-planning` → `/product-design` (draft) → `/product-cto` and
   `/product-ux` (either order) → `/product-design` (final, seeds) → `/feature-brd <seed>`
   in the target repo. `product.sh set` enforces it: the design needs an approved
   product.md; approving the design needs done (or skipped, with a reason) CTO and UX
   reviews and a passing check.
   Reopening an approved doc marks the one built on it stale.
2. **Statuses change only through `product.sh set`,** never by editing front matter. A
   person approves (`--by`), never the agent (§7 applies, with `product.sh` in place of
   `tracker.sh`).
3. **Traceability.** IDs are stable and never reused. Every use case names a persona and a
   goal; every feature names a use case and a slice; no feature depends on one in a later
   slice. `product.sh check <product>` verifies it and must pass before approval.
4. **Evidence.** Every claim is tagged founder (or cto), research (with a link) or
   assumption. Market sizes, prices, vendor limits and regulations are never stated from
   memory.
5. **Seeds connect the levels.** `/feature-brd` given a seed path reads the seed and the
   product docs, asks only what they leave open, and records the link both ways:
   `product: <product>/<F-id>` in the BRD front matter and
   `product.sh seed <product> <F-id> brd --repo <repo> --feature <slug>`.
   `/feature-close` sets the seed to `done`.
6. **Backups.** The product home is not a repository. Suggest a synced or backed-up
   folder, or `git init` in it, the first time.

## 17. UX: screens, states and mockups

Features with UI get a UX spec before the HLD (`/feature-ux`); products get one before the
design is approved (`/product-ux`). The designer is the most senior in the room: fewest
steps, every state, consistency with the design system, accessible by default, exact words.

1. **What counts as UI:** anything people see or operate: screens, emails, push and SMS
   text, admin tools, CLI output. No UI → `ux` is `not_needed`, recorded by a person with a
   reason; the review flags UI files (`ui_paths`) changed under it.
2. **IDs.** Screens `SC1, SC2...`, UX criteria `UX-1, UX-2...`. Tests for a UX criterion
   are named `UX-n: ...` like acceptance criteria; `ac-coverage.sh <ux.md>` finds them.
3. **States.** Every screen lists `default` and every other state it can be in (`loading`,
   `empty`, `error`, `offline`, `no-permission`, `partial`, `success`, `disabled`). A state
   the spec lists and the code doesn't handle is a Major review finding.
4. **Mockups** are low-fi HTML, one per screen, from `skills/_shared/wireframe-template.html`:
   greyscale, real copy, one `<section data-state="...">` per state, self-contained (no
   network). `SCRIPTS/ux-check.sh <spec>` checks the spec and mockups agree; it must pass
   before approval.
5. **The design system first.** Reuse the components and tokens in `design_system` and the
   screens nearest to the feature. A new component needs a reason in `ux.md`.
6. **Downstream.** The HLD serves every screen and state; the LLD maps screens to
   components and UX criteria to tests; the plan puts every `UX-n` in a task; the build
   builds screens as specified (a gap goes to the user and `/feature-change`, never silently
   into code); the review checks the UI against `ux.md` (checklist §2a).
