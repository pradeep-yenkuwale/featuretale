---
name: feature-build
description: "Stage 5 of the featuretale flow: build a feature's approved plan tasks test-first (baseline, failing test, code, regression check, one commit per task). Use when the user asks to implement, build or continue a feature that has an approved plan: 'start building X', 'do the next task', 'implement T3', or 'continue' when the next stage is execution. Not for code requests outside a planned feature; those go to small-change or fix-bug."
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

# /feature-build: build the planned tasks (stage 5)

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
  (default, §3a) before anything else. Never start a different task while one is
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
   tell the developer before changing it.
3. **Baseline:** run the existing tests for those components (`cmd_test_file`, or `cmd_test`
   if scoping is not possible). Record pass/fail counts in the tracker so a later session
   can resume: `tracker.sh log <slug> "<Tn> baseline: <p> passed, <f> failed (<command>)"`.
   **If the baseline is already red, stop and ask.** Don't build on a red baseline.
4. **Red:** write the tests the task lists first, named as planned (`AC-n: ...`). Run them and
   confirm they fail for the right reason.
5. **Green:** implement the minimum change that follows the LLD. Run the task's verify command.
6. **Regression:** rerun the baseline tests. Any test that passed before and fails now is a
   regression: fix it, or stop. **Never edit or delete an existing test to make it pass
   without asking.**
7. **Refactor:** clean up within the task's scope; rerun verify + baseline.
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

1. `tracker.sh task <slug> <Tn> in_progress`. Re-read the task in `plan.md`, its LLD
   sections, and its tracker log lines (baseline, decisions).
2. Show the work so far: `git status --porcelain`, `git diff --stat`, and which of the
   task's files are touched. Never discard, reset or stash them without an explicit yes.
3. **Baseline.** Use the logged `<Tn> baseline:` line. If none was logged, the baseline
   can't be read from the current tree (it already has changes). Ask whether to measure it
   at the last commit: on yes, `git stash push --include-untracked -m "featuretale <Tn> baseline"`,
   run the baseline, `git stash pop`, and log it. On no, run the tests now and treat any
   failure outside the task's own tests as "needs a look", not as proof of a regression.
4. **Find the step reached** and continue the loop in §3 from there:
   - the task's planned tests don't exist yet → step 4 (Red). If code changes already
     exist, write the tests anyway and log "<Tn>: tests written after partial code".
   - the tests exist and fail → step 5 (Green).
   - the tests pass → step 6 (Regression), then refactor, lint, commit.
5. Stop rules (§4) count attempts in this session only.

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
   `${CLAUDE_PLUGIN_ROOT}/scripts/ac-coverage.sh architectures/<slug>/brd.md`. Report each
   result as PASS / FAIL / NOT-EVALUATED (conventions §11). A FAIL here means work is left:
   add the missing tests before handing over to review.
2. If green: `tracker.sh set <slug> execution done` (moves to `current_stage: review`),
   `tracker.sh validate <slug>`, commit any tracker change as `chore(<slug>): execution done`.
3. Next: **`/feature-review <slug>`**.

If tasks remain, report progress (`tracker.sh get <slug>`) and the next unblocked task.
