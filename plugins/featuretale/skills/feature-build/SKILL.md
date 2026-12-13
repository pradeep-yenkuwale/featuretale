---
name: feature-build
description: "Stage 6 of the featuretale flow: build a feature's approved plan tasks test-first (baseline, failing test, code, regression check, one commit per task). Use when the user asks to implement, build or continue a feature that has an approved plan: 'start building X', 'do the next task', 'implement T3', or 'continue' when the next stage is execution. Not for code requests outside a planned feature; those go to small-change or fix-bug."
argument-hint: "[feature-slug] [task-id | next | all | resume]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - Bash
---

# /feature-build: build the planned tasks (stage 6)

**Run by:** a developer or an autonomous agent. **Writes:** code, tests, one commit per task,
task status in the tracker.

`Bash` is unrestricted here because tasks run the project's own build and test commands.
Still: never `git push`, never force, never rewrite history, never skip hooks, never touch
files outside the repo.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Pick the feature

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop). Use only its commands.
3. **No slug in `$ARGUMENTS`:** run `${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh --planned`
   and show the list (e.g. `one-to-one-voice-calling (execution 4/11)`), then ask which one.
   If the list is empty, say so and suggest `/feature-status`.
4. **Branch:** must be `feature/<slug>`. If not, list local `feature/*` and `bugfix/*` branches
   (`check-branch.sh --list`) and offer to switch, only after a yes and only with a clean
   tree. A remote-only branch: `git switch feature/<slug>` (creates the tracking branch).
5. **Gate:** `plan` must be `approved`, with no earlier stage `stale` or reopened (else stop,
   or override with reason). If `execution` shows `stale` but the plan has been re-approved
   since the change, continue: the first task you start sets execution back to `in_progress`. **Clean tree:** `check-branch.sh --clean`; if dirty, show the changes and ask
   whether to continue. Uncommitted changes in the files of an `in_progress` task are that
   task's unfinished work: expected, not a reason to stop (resume it, §3a).

## 2. Interview

- **Interrupted work first.** If any task is `in_progress`, a previous session stopped in
  the middle of it. Name it, show its uncommitted changes, and offer to **resume** it
  (default, §3a) before anything else. If several are `in_progress`, list each with the
  uncommitted files that match its planned files and ask which to resume; set the others
  back to `todo` only if the user says so. Never start a different task while one is
  `in_progress` unless the user says so; then set the interrupted one back with
  `tracker.sh task <slug> <Tn> todo` and leave its changes where they are.
- **Blocked tasks.** List each with its reason. If the user now gives the decision, log it
  (`tracker.sh log <slug> "decision: <Tn> <answer>"`) and resume the task (§3a).
- ★ Which tasks: **next** unblocked, a specific id, or **all** remaining? (Take it from
  `$ARGUMENTS` if given.) A task is unblocked when it is `todo` and every `after:` dependency
  is `done`. List them with `tracker.sh tasks <slug>`.
- Pause for review after each task, or run through? (Default: pause after each task.)

## 3. Loop per task

For each selected task, re-read **only** that task in `plan.md` and the LLD sections it links
(not the whole LLD; this keeps context small on large features).

1. **Start:** `tracker.sh task <slug> <Tn> in_progress`.
2. **Impact check:** compare the files you will touch with the LLD impact map (§10). List
   any connected code the map missed (callers via Grep). If something high-risk was missed,
   tell the developer before changing it. **Skipped stage?** If the tracker shows `hld` or
   `lld` as `skipped`, check this task against that stage's signs (conventions §4.9): a new
   table or migration, a new API, an event another service consumes, a new integration,
   an auth change... If the task needs one that the skip reason and the design notes don't
   cover, stop before writing that code, highlight it, and let the developer choose
   (write the stage, record the decision, or accept the risk). Log the decision.
3. **Baseline:** run the existing tests for those components (`cmd_test_file`, or `cmd_test`
   if scoping is not possible). Record pass/fail counts in the tracker so a later session
   can resume: `tracker.sh log <slug> "<Tn> baseline: <p> passed, <f> failed (<command>)"`.
   **If the baseline is already red, stop and ask.** Don't build on a red baseline.
4. **Red:** write the tests the task lists first, named as planned (`AC-n: ...`, `UX-n: ...`). Run them and
   confirm they fail for the right reason: the missing behaviour, not a typo, an import
   error or a broken fixture (fix those and rerun). Then, **before writing any code**, log
   the evidence (conventions §10):
   `tracker.sh log <slug> "<Tn> red: <test names> failing (<short reason>)"`.
   If a new test passes straight away, the behaviour already exists: stop and tell the
   developer (the task may be unnecessary, or the test may not test what it should), and
   log `<Tn> red: not observed (<why>)` if they decide to go on.
5. **Green:** first the reuse check (conventions §13): search `shared_paths` and the
   codebase for constants, helpers and services that already do part of the job, and use
   them; anything the LLD planned as new shared code goes where it said. Then implement
   the minimum change that follows the LLD, with imports only in the allowed direction.
   A UI task builds its screen exactly as `ux.md` and the mockup give it: every listed
   state, the exact copy, the named components and tokens, the accessibility rules. A gap
   or a better idea goes to the user and `/feature-change`, never silently into the code.
   Name every function, variable and object key after its responsibility, and comment
   only purpose and need, within 1–3 lines (§13 "Names" and "Comments"). Before touching a
   commented block, read its comment and update it in place if the change makes it wrong.
   **Comment check** (conventions §13), for every comment you add or change:
   no comment on a single enum member, map/object entry or list item (one line above the
   whole declaration if they share a reason, or a named constant); 1–3 lines, only where a
   reader would otherwise miss a fact; no history, task ids, naming stories or "same as
   above"; edit an existing comment in place, never stack a new one on it; facts about
   other services go in `_service.md`. The file's existing habit doesn't count: if it
   comments every line, don't copy it.
   Run the task's verify command. A new shared module, pattern or cross-module move the
   LLD didn't plan: stop and ask (§13 "Design changes").
6. **Regression:** rerun the baseline tests. Any test that passed before and fails now is a
   regression: fix it, or stop. **Never edit or delete an existing test to make it pass
   without asking.**
7. **Refactor:** clean up within the task's scope:
   - replace magic strings and numbers with constants; extract logic duplicated within
     the feature, or duplicating an existing helper or service, onto the shared code;
   - `${CLAUDE_PLUGIN_ROOT}/scripts/code-check.sh complexity --worktree`: split any
     function the task added or changed that is above `complexity_max` into small,
     reusable functions (§13). Functions over the limit that the task didn't touch are
     logged as suggestions, not rewritten;
   - `${CLAUDE_PLUGIN_ROOT}/scripts/code-check.sh deps --worktree`: a FAIL means this task
     created a cycle; fix it the §13 way before committing;
   - read the task's own diff (`git diff`) for names and comments (§13): rename vague
     names the task added (*data*, *obj*, *name1*, *temp*) in the repo's casing; delete comments that restate
     the code or record history ("added for T3", "updated:"); cut comments over 3 lines;
     make sure every existing comment on a changed block still describes it, rewritten in
     place rather than appended to;
   - `${CLAUDE_PLUGIN_ROOT}/scripts/code-check.sh comments --worktree`: fix each listed
     comment (delete it, move one line above the whole declaration, or edit it in place),
     or keep it with `tracker.sh log <slug> "comment kept: <file:line> (<why>)"`;
   - rerun verify + baseline.
8. **Lint:** run `cmd_lint` if defined.
9. **Commit:** the task's status goes in the same commit as its code. A commit cannot
   contain its own SHA, so the SHA is recorded right after and rides along with the next
   commit:
   1. `tracker.sh task <slug> <Tn> done`
   2. `git add <task files> architectures/<slug>/tracker.md` (only this task's files; never
      `git add -A` with unrelated changes)
   3. `git commit -m "feat(<slug>): <Tn> <title>"` (review fix tasks:
      `fix(<slug>): F<n> <title>`)
   4. `tracker.sh task <slug> <Tn> done --commit $(git rev-parse --short HEAD)`. This leaves
      `tracker.md` modified, which is expected: it is committed with the next task, or in
      `chore(<slug>): update tracker` at the end. Don't amend.
   A modified `tracker.md` alone does not count as a dirty tree for the next task.
10. **Suggestions:** refactors you noticed outside the task are **logged, not done**:
    `tracker.sh log <slug> "suggestion: <refactor> in <file> (seen during <Tn>)"`.
11. If pausing, show what changed, the test results and the next unblocked task, and ask to
    continue.

## 3a. Resume an interrupted or unblocked task

A task found `in_progress` (or `blocked` with a decision now given) restarts from where it
stopped, not from the top, and keeps the work already done:

1. **Commit step interrupted?** The commit step marks the task `done`, commits, then
   records the SHA, so a session can stop between any two of these. Look for the task's
   commit: `git log <base>..HEAD --format='%h %s'`, subject naming the task id per
   `commit_convention` (e.g. `feat(<slug>): T3 ...`).
   - **Commit found** (task `done` without a SHA, or `in_progress` after a manual commit):
     show it and ask "T3 is already committed as `<sha>`. Record it?" On yes,
     `tracker.sh task <slug> <Tn> done --commit <sha>` and move on. Don't redo the work.
   - **No commit, task `done` without a SHA, task files uncommitted:** it stopped before
     the commit. Rerun the task's verify command and the baseline tests, then finish step 9
     (commit, record the SHA).
   - Otherwise continue below.
2. `tracker.sh task <slug> <Tn> in_progress`. Re-read the task in `plan.md`, its LLD
   sections, and its tracker log lines (baseline, decisions).
3. Show the work so far: `git status --porcelain`, `git diff --stat`, split into **this
   task's files** (planned files, plus new files in the same folders) and **other changes**.
   Ask about the other changes: part of this task, or leave them out. Changes left out are
   never staged in this task's commit (step 9 already adds only the task's files). Never
   discard, reset or stash anything without an explicit yes.
4. **Baseline.** Use the logged `<Tn> baseline:` line. If none was logged, the baseline
   can't be read from the current tree (it already has changes). Ask whether to measure it
   at the last commit: on yes, `git stash push --include-untracked -m "featuretale <Tn> baseline"`,
   run the baseline, `git stash pop`, and log it. On no, run the tests now and treat any
   failure outside the task's own tests as "needs a look", not as proof of a regression.
5. **Find the step reached** and continue the loop in §3 from there:
   - the task's planned tests don't exist yet → step 4 (Red). If code changes already
     exist, write the tests anyway; they may pass at once, so log
     `<Tn> red: not observed (tests written after partial code)`.
   - the tests exist and fail → step 5 (Green). If no `<Tn> red:` line was logged, log it
     now from this run (it is a real failing run, before the rest of the code).
   - the tests pass → step 6 (Regression), then refactor, lint, commit.
6. Stop rules (§4) count attempts in this session only.

## 4. Stop rules

Stop the loop, mark the task blocked, and ask the developer when:

- the verify command or tests fail **twice** after fixes, or
- the fix would go against the LLD (different API shape, schema, state machine), or
- the baseline was red, or a regression can't be fixed inside the task.

Run `tracker.sh task <slug> <Tn> blocked --reason "<why>"` and
`tracker.sh log <slug> "decision needed: <question>"`. **Never quietly change the design**; a
design change goes through `/feature-change <slug>`.

## 5. Finish

When every task is `done`:

1. Run the full suite (`cmd_test`) and coverage (`cmd_coverage`) once, then
   `${CLAUDE_PLUGIN_ROOT}/scripts/changed-coverage.sh` and
   `${CLAUDE_PLUGIN_ROOT}/scripts/ac-coverage.sh architectures/<slug>/brd.md` (and
   `... architectures/<slug>/ux.md` when the feature has one),
   `${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh red-check <slug>`, and
   `${CLAUDE_PLUGIN_ROOT}/scripts/code-check.sh complexity`, `... deps` and `... comments`. Report each result as
   PASS / FAIL / NOT-EVALUATED (conventions §11). A coverage or AC FAIL means work is left:
   add the missing tests before handing over to review. A red-check FAIL can't be fixed
   after the fact: say which tasks have no red evidence; the review reports it.
2. **Service context** (conventions §15): compare what the feature built with
   `architectures/_service.md`: new or changed exposed APIs and events (with known
   consumers), dependencies (internal/external, sync/async, timeout), and stores, using the
   HLD §3a and §6, the LLD and the diff. Add, change or remove the rows, each with its
   evidence, set `updated:` to today, show the diff, and commit
   `docs(<slug>): update service context`. Nothing changed → say so and skip.
3. If green: `tracker.sh set <slug> execution done` (moves to `current_stage: review`),
   `tracker.sh validate <slug>`, commit any tracker change as `chore(<slug>): execution done`.
4. Next: **`/feature-review <slug>`**. If the HLD (§7) or BRD sets performance targets
   (latency, throughput, users) or the feature is on a hot path, first offer the optional
   **`/feature-loadtest <slug>`** to see how the system behaves under load. If it is
   `changes_requested` (the fix tasks came from a load test), say that the next step is
   `/feature-loadtest <slug>` again, to confirm the fix.

If tasks remain, report progress (`tracker.sh get <slug>`) and the next unblocked task.
