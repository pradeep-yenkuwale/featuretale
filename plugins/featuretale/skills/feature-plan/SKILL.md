---
name: feature-plan
description: "Stage 5 of the featuretale flow: turn the approved BRD, HLD and LLD into plan.md, small test-first tasks with verify commands, and fill the tracker's Tasks table. Use when a feature's LLD is approved and the user asks to plan, break down or sequence the work, or says 'continue' or 'next step' on a feature whose next stage is plan."
argument-hint: "[feature-slug]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - Bash(git status *)
  - Bash(git branch *)
  - Bash(git switch *)
  - Bash(git rev-parse *)
  - Bash(git add *)
  - Bash(git commit *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-plan: plan.md and tracker tasks (stage 5)

**Run by:** tech lead or the developer. **Writes:** `architectures/<slug>/plan.md` and the
Tasks table in `tracker.md` (through `tracker.sh task`).

This stage adds **no new requirements**. If something needed for a task is missing from the
BRD/HLD/LLD, record it as an Open question and suggest `/feature-change`. Don't invent it.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context and gate

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop).
3. Resolve the slug; be on `feature/<slug>`.
4. Gate: `brd` must be `approved`; `hld` and `lld` each `approved` or `skipped` (else stop
   and offer: write it, skip it as a recorded decision (conventions §4.9), or override).
   If `lld` is `skipped`, `plan.md` adds an **Impact map** and, per task, the exact
   interfaces it changes (API shape, schema, error cases); if `hld` is also skipped, add
   short **Architecture notes** too. Read only the docs that exist. While breaking the work
   into tasks, re-check the signs for each skipped stage (conventions §4.9 "Keep
   checking") and highlight any task that hits one before planning around it.
   If `plan` is `approved` → `/feature-change`. If `draft`/`in_review` → offer to resume. If it is `stale`, read the tracker log for the upstream change, update this doc for it only (add a Change history entry), set it `in_review`, and go straight to approval (re-confirmation).
5. Read `brd.md`, `hld.md`, `lld.md` in full. `tracker.sh set <slug> plan draft`. New
   shared pieces from the LLD's *Reuse and dependencies* section (constants, helpers,
   common services) become their own early tasks, so later tasks reuse them instead of
   each writing a local copy.

## 2. Interview

Use `${CLAUDE_SKILL_DIR}/questions.md`. Ask about `_project.md` commands only if they are
missing or no longer match the repo.

## 3. Produce

1. Template: `architectures/_templates/plan.md` if present, else `${CLAUDE_SKILL_DIR}/template.md`.
2. Build the task list from the LLD change list, impact map and AC → test table:
   - **Characterisation tests first:** every high-risk impact-map item without tests gets a
     task (`T1`, `T2`, ...) that adds tests for current behaviour *before* any change.
   - **Tests-first ordering inside each task:** list the tests to add before the code.
   - **Size:** one commit, about half a day. Split anything larger.
   - Each task has: goal, files to touch, LLD section link (`lld.md §3.2`), dependencies
     (`after: T2`), tests to add (with `AC-n` names where relevant), a **verify command**
     (from `_project.md` `cmd_test_file` / `cmd_test`, made specific), and a definition of done.
   - Group tasks into milestones if the user asked for an order (e.g. backend first).
   - Add a final task to run the full suite + coverage if the plan doesn't already end that way.
3. Check: every `AC-n` from the BRD, and every `UX-n` from `ux.md` if there is one, appears
   in at least one task's tests (UI tasks name the screen, `SC-n`, and its mockup). Every LLD
   change-list row appears in at least one task. List any gap and fix it before approval.
4. Write `architectures/<slug>/plan.md`.
5. For each task: `tracker.sh task <slug> <Tn> todo --title "<short title>" [--owner "<name>"]`.
6. `tracker.sh set <slug> plan in_review`.

## 4. AI suggestions

3–7 suggestions (conventions §6). For a plan, look for: tasks to split or reorder, risky
tasks to move earlier, a feature-flag kill switch, missing rollback or migration
dry-run tasks, parallelisable work. Record accept / reject / later; fold accepted ones in
(update tracker rows with `tracker.sh task` if tasks change).

## 5. Approve and hand off

1. Summarise: N tasks in M milestones, characterisation tests, AC coverage, owners, risks.
2. Ask: **"Approve this plan as final? (yes / changes)"** and who approves.
3. On yes: `tracker.sh set <slug> plan approved --by "<name>"` (`--self` if author) → the
   tracker moves to `current_stage: execution`. `tracker.sh validate <slug>`. Commit
   `plan.md` + `tracker.md` as `docs(<slug>): plan approved`.
4. Next: **`/feature-build <slug>`**. A developer or an autonomous agent can run it with no
   extra context.
