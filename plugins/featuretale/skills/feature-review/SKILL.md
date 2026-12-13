---
name: feature-review
description: "Stage 7 of the featuretale flow: independent review of a feature/* or bugfix/* branch against its docs by the feature-reviewer subagent; writes review.md with GO / NO-GO and a ready-to-paste PR/MR description. Use when the user asks to review the branch, check whether it is ready to merge, or prepare or describe the PR/MR, or says 'continue' after all tasks are done."
argument-hint: "[feature-slug | bugfix-branch]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - Agent
  - Bash
---

# /feature-review: review and development sign-off (stage 7)

**Run by:** the developer before raising the PR/MR; a tech lead can also run it.
**Writes:** `review.md` next to the feature's docs, fix tasks on NO-GO, a PR/MR description.
Also reviews `/small-change` and `/fix-bug` branches against `mini-spec.md` / `bugfix.md`.

Read-only on code: this skill never edits source or tests. `Bash` is used for git, the
project's test/lint/coverage commands and the featuretale scripts. Never push or open the PR/MR.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context and branch rule

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop).
3. **Branch rule:** run `${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh`. The branch must
   match `feature/<slug>` or `bugfix/<id>-<slug>`. If it does not:
   list `check-branch.sh --list`, ask which one to switch to (or take it from `$ARGUMENTS`),
   and switch **only after a yes** and **never with uncommitted changes**
   (`check-branch.sh --clean`). Then re-run the check. The slug comes from the branch name.
4. Determine the kind and its spec docs:
   - `feature/<slug>` + `architectures/<slug>/tracker.md` → **feature**: `brd.md`, `hld.md`,
     `lld.md`, `plan.md`, `tracker.md`. A stage the tracker shows as `skipped` has no doc;
     use the section that absorbed it (conventions §4.9). Gate: `execution` must be `done`
     (else stop, or override with reason), and the optional `loadtest` must not be
     `in_progress`, `changes_requested` or `stale` (tracker.sh enforces it; next step
     `/feature-loadtest <slug>`). Then `tracker.sh set <slug> review in_progress`.
   - `feature/<slug>` + `architectures/small-changes/<slug>/mini-spec.md` → **small change**.
   - `bugfix/<id>-<slug>` + `architectures/bugfixes/<id>-<slug>/bugfix.md` → **bug fix**.
5. `git-host.sh info` → PR or MR wording and the default base branch.

## 2. Interview

- ★ Base branch for the diff? (default from `_project.md`, e.g. `main` or `develop`)
- Areas the reviewer should focus on, or known gaps that are accepted? (accepted gaps are
  recorded in review.md, not silently ignored)

## 3. Mechanical checks (run them yourself, record exact results)

On `git log <base>..HEAD` and `git diff <base>...HEAD`:

1. **Tasks:** feature → every `tracker.sh tasks <slug>` row is `done` and has a commit that
   exists in `git log <base>..HEAD`. Small change / bug fix → every task in the spec is ticked.
2. **Tests and lint:** run `cmd_test` and `cmd_lint`. Record pass/fail counts.
3. **Coverage:** run `cmd_coverage`, then
   `${CLAUDE_PLUGIN_ROOT}/scripts/changed-coverage.sh --base <base>`. Copy its `result`,
   `pct`, `gate`, `reason` and `unmeasured` files exactly. **Never estimate coverage** by
   reading code or from per-file totals. If the script says NOT-EVALUATED, the gate is
   NOT-EVALUATED with its reason, not PASS. List `unmeasured` source files as a Major
   finding (changed code that no coverage run sees).
4. **AC → tests:** `${CLAUDE_PLUGIN_ROOT}/scripts/ac-coverage.sh architectures/<slug>/brd.md`
   (small change: the mini-spec; bug fix: `--bug <id>`). Every id must be `found`, and each
   found test must have run and passed in step 2 (check the test output for its name).
   Record the `level` (`ac_test_level`) in review.md. If a found test is below that level
   (e.g. a mocked unit test where the profile says `integration`), that's a Major finding.
5. **Test first:** feature → `${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh red-check <slug>`; copy
   its result and rows. Small change → every ticked task has a `<Tn> red:` line in the
   mini-spec Log. Bug fix → `bugfix.md` has the failing output of the `BUG-<id>` test from
   before the fix. A done task with no red evidence is a **Major** finding ("test-first
   not evidenced for Tn"). "Not observed" lines are NOT-EVALUATED with their reason and
   listed for sign-off.
6. **Hygiene in the diff:** secrets (keys, tokens, passwords, private URLs), debug output
   (`console.log`, `print(`, `println`, `System.out`, `fmt.Println`, `dbg!`, `var_dump`,
   `debugPrint`, `debugger`, ...), new `TODO`/`FIXME`, commented-out code, unrelated
   files, commit messages not following the convention.
7. **Code level:** `${CLAUDE_PLUGIN_ROOT}/scripts/code-check.sh complexity --base <base>`,
   `... deps --base <base>` and `... comments --base <base>`; copy each result. Each listed
   comment without a `comment kept:` line in the tracker log is a finding: `history` or
   `appended` → **Major**; `entry`, `long`, `comparison`, `naming` → Minor. Complexity over the limit in a function the
   branch added or changed is a **Major** finding; over the limit only in untouched
   functions of a changed file is a Minor note. A cycle through a changed file is a
   **Blocker**. Then read the diff for reuse (conventions §13): duplicated helper or service
   logic, or a magic string/number where a constant exists → **Major**, citing the
   existing `file:line`; an import in the wrong direction → **Major**; an unnecessary
   abstraction → Minor.
8. **Service context** (conventions §15): list the exposed APIs and events, dependencies
   and stores the diff adds, changes or removes, and compare with the branch's
   `architectures/_service.md`. Any not reflected there → **Major** ("service context not
   updated: <item>"). No such changes → NOT-EVALUATED ("no connection or data changes"),
   shown as n/a. No `_service.md` → NOT-EVALUATED ("no service context; /flow-setup --refresh").
8b. **UI against the UX spec** (feature with `ux` approved): `ac-coverage.sh
   architectures/<slug>/ux.md` (every `UX-n` has a passing test, or is marked manual in the
   LLD with a named checker) and `ux-check.sh architectures/<slug>/ux.md`. The subagent
   compares the changed screens with `ux.md` and the mockups (checklist §2a). `ux` is
   `not_needed` but the diff changes files under `ui_paths` (`_project.md`; else
   components, views, screens, pages, widgets, templates, styles) → Major ("UI changed,
   no UX spec"). No UI and no UI files → NOT-EVALUATED, shown as n/a.
9. **Migrations:** each has a down/rollback path. No migrations in the diff → NOT-EVALUATED
   ("no migrations"), shown as n/a.
10. **Behaviour under load** (feature only): read the `loadtest` status and `loadtest.md`.
   - `approved` → copy its behaviour summary (capacity within targets, knee, saturation,
     recovery) and its targets result into review.md. Findings the person accepted are
     listed as accepted, with who accepted them.
   - `skipped` → NOT-EVALUATED with the logged reason.
   - `not_started` and the HLD §7 or BRD sets performance targets → NOT-EVALUATED
     ("performance targets set, no load test run"), listed for sign-off. No targets →
     NOT-EVALUATED ("no performance targets"), shown as n/a.
   - Code changed after the load test (it went `stale` and was re-confirmed without a new
     run) → say so in the summary.

**Every check gets PASS, FAIL or NOT-EVALUATED** (conventions §11). A check that has nothing
to measure (no coverage data, no ACs in the spec, the HLD defines no metrics) is
NOT-EVALUATED with a reason. It never passes by default.

## 4. Independent review (subagent)

Launch the **`featuretale:feature-reviewer`** subagent (fall back to `feature-reviewer` if the
scoped name is not found). It gets only the docs and the diff, so it is not grading work it
just wrote. Give it:

- the repo root, base branch, kind, and the list of spec doc paths;
- `${CLAUDE_SKILL_DIR}/checklist.md`;
- the mechanical results from step 3 with their PASS / FAIL / NOT-EVALUATED results (as
  facts, not opinions);
- the user's focus areas and accepted gaps.

Do **not** pass it your own opinion of the code or the conversation history.

## 5. Verdict and review.md

1. Merge the subagent's findings with the mechanical results. Each finding: **Blocker /
   Major / Minor**, `file:line`, what is wrong, the fix.
2. **Automatic NO-GO** (Blocker) if any gate is **FAIL**: an AC has no passing test;
   changed-line coverage is below the gate; a baseline test now fails; tests or lint fail; a
   plan task is not done or has no commit; a secret is in the diff; a migration can't be
   rolled back.
3. Verdict: **GO** = no Blockers. **NO-GO** = one or more Blockers.
   A GO with NOT-EVALUATED gates is written **"GO — N gates not evaluated"** everywhere the
   verdict appears (review.md heading, summary, PR/MR description), followed by the list.
   It must never look like a clean GO.
4. Write `review.md` from `architectures/_templates/review.md` or `${CLAUDE_SKILL_DIR}/template.md`
   into the feature folder (`architectures/<slug>/`, `small-changes/<slug>/` or
   `bugfixes/<id>-<slug>/`). Include the impact map with a tick per item (✓ tested / ✗ gap).
5. **AI suggestions:** non-blocking follow-ups written as ready-to-file tickets (title, why,
   size). Ask accept / reject / later.

## 6. Exit

Show the verdict, Blocker/Major counts and the top 3 findings, then:

- **GO:** ask the developer to confirm: **"Accept GO and sign off the review? (yes / changes)"**.
  If any gate is NOT-EVALUATED, the question names each one with its reason ("Coverage not
  evaluated: no per-line data. Accept?"). A plain "yes" covers only the gates listed in the
  question. On yes, for each unevaluated gate run
  `tracker.sh log <slug> "NOT-EVALUATED accepted by <name>: <gate> (<reason>)"`, then
  `tracker.sh set <slug> review approved --by "<name>"`, `tracker.sh validate <slug>`. Write the PR/MR description section of review.md and save it
  also to `architectures/<slug>/pr-description.md`. Commit `review.md`, the description and
  the tracker as `docs(<slug>): review GO`. Print the command from
  `git-host.sh pr-command "<title>" architectures/<slug>/pr-description.md <base>` for the
  developer to run after pushing. Do not run it.
- **NO-GO:** add one fix task per Blocker (and per Major the user chooses) to `plan.md`
  under **Review fix tasks** (ids `F1`, `F2`, ... same format as other tasks), then for a
  feature `tracker.sh task <slug> F<n> todo --title "<title>"` for each, and
  `tracker.sh set <slug> review changes_requested --by "<name>"` (moves the feature back to
  execution). Commit as `docs(<slug>): review NO-GO`. Next: **`/feature-build <slug>`**,
  then `/feature-review` again.
- Small change / bug fix: same verdict rules; record the verdict in `review.md` and set
  `status:` in the spec's front matter to `review-go` or `review-no-go` (fix tasks go into
  the spec's task list).
