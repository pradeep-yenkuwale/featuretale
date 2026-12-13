---
name: feature-continue
description: "Pick up featuretale work where it stopped: find the feature, small change or bug fix you were on, work out exactly where it stopped (stage, interrupted or blocked task, uncommitted changes, stale docs, review fixes, already merged), confirm it with the user in a short interview, and hand off to the right step with that context. Use when the user wants to carry on: 'continue', 'resume', 'pick up where I left off', 'carry on with X', 'what was I doing?', 'next step on X'. Read-only until the user confirms."
argument-hint: "[feature-slug | bugfix-branch]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - AskUserQuestion
  - Skill
  - Bash(git status *)
  - Bash(git branch *)
  - Bash(git switch *)
  - Bash(git log *)
  - Bash(git diff *)
  - Bash(git show *)
  - Bash(git rev-parse *)
  - Bash(git rev-list *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh get *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh tasks *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh validate *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh get *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh tasks *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh validate *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
---

# /feature-continue: resume where the work stopped

**Writes:** nothing. It finds the work, works out where it stopped, confirms that with the
user, and hands off to the skill that does the next step. It never edits the tracker,
commits, stashes, pulls or discards. The only tracker commands it runs are `get`, `tasks`
and `validate`.

**Started automatically?** If the user did not type this command, first follow conventions
§12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load and check the repo

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop) and run
   `profile-check.sh`; show its warnings.
3. **Git state:** `${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh --git-state`. If it reports a
   merge, rebase, cherry-pick, revert, bisect or unmerged files, **stop**: show the lines and
   say the user must finish or abort it first. Never hand off on top of it.

## 2. Find the candidates

Collect, without asking yet:

- the current branch (`check-branch.sh`), if it is `feature/<slug>` or `bugfix/<id>-<slug>`;
- `$ARGUMENTS`, if a slug or branch was given;
- unfinished work: `find-features.sh` (features and small changes not `done`, local and
  remote) and `check-branch.sh --list` rows of kind `bugfix`;
- for each: last commit time (`git log -1 --format=%cr <branch>`), and whether it is
  already merged (`check-branch.sh --merged <branch>`).

## 3. Interview: which work, and what happened since

Use `${CLAUDE_SKILL_DIR}/questions.md`. Rounds of ≤ 4, one question at a time where the answer
changes the next question. Ask only what the repo can't tell you, and pre-fill suggested
answers from what you found.

1. **Which work** (skip if `$ARGUMENTS` named it and it exists): offer the current branch's
   work first, then the others, most recently committed first, each with its stage and
   progress (e.g. `payments-refund-flow · execution 3/7 · 2 h ago`).
2. **Branch.** If the chosen work is on another branch: check `git status --porcelain`.
   Uncommitted changes belong to the current branch's work: show them and ask how to
   proceed (the user commits or stashes them; you don't). Switch with `git switch <branch>`
   only after a yes and a passing `check-branch.sh --clean`. A remote-only branch: `git
   switch <branch>` creates the local tracking branch.
3. **Remote:** if `git status -sb` shows the branch behind its upstream, say by how many
   commits and ask whether they want to pull first. Never pull yourself.

## 4. Work out where it stopped (read only)

**Feature** (`architectures/<slug>/tracker.md`):

- `tracker.sh get <slug>`: `current_stage` and every stage status.
- `tracker.sh tasks <slug>`: tasks `in_progress`, `blocked` (with reasons), next unblocked
  `todo`, done/total.
- For each `in_progress` task, and each `done` task with no commit SHA: does a commit for it already exist
  (`git log <base>..HEAD --format='%h %s'`, subject naming the task id per
  `commit_convention`)? Which of its planned files have uncommitted changes?
- `git status --porcelain`: uncommitted changes, split into **task files** (of an
  `in_progress` task), **doc drafts** (`architectures/<slug>/*.md` other than tracker.md),
  **UX mockups** (`architectures/<slug>/ux/`), **tracker.md** (expected: a SHA waiting for the next commit), and **other**.
- Last 5 lines of the tracker log and `git log -5 --oneline`.
- `review.md` verdict if present (NO-GO → fix tasks `F<n>` are the work).

**Small change** (`architectures/small-changes/<slug>/mini-spec.md`): its `status:`, the first
unticked task, its Log, and uncommitted changes.

**Bug fix** (`architectures/bugfixes/<id>-<slug>/bugfix.md`): its `status:` and the first
section without a result (reproduced → failing test → root cause → baseline → fix → verify).

## 5. Decide the next step

| Where it stopped | Next step |
| --- | --- |
| Branch already merged (`check-branch.sh --merged`) and tracker not `done` | `/feature-close <slug>`. It can't be started automatically: tell the user to type it |
| A stage doc in `draft` / `in_review` / `changes_requested` | that stage's skill, resuming the draft (uncommitted draft included, conventions §4.8) |
| A stage `stale` | that stage's skill (re-confirmation, conventions §4.4) |
| Stage approved or `skipped`, next stage `not_started` | the next stage's skill (a skipped stage, or ux `not_needed`, counts as approved). BRD approved and `ux` `not_started` → `/feature-ux <slug>`, which records `not_needed` with the owner if the feature has no UI |
| A task `in_progress` | `/feature-build <slug> <Tn>`: resume it (§3a there). Several → the one the user picked in §6 |
| A task `done` without a SHA, or `in_progress` with its commit already made | `/feature-build <slug> <Tn>`: it records the existing commit, or finishes the interrupted commit step (§3a.1), instead of redoing the task |
| Only `blocked` tasks | the decision from §6, then `/feature-build <slug> <Tn>` |
| Tasks `todo`, none in progress | `/feature-build <slug> next` |
| All tasks done, execution not `done` | `/feature-build <slug>` finish step (§5) |
| Review `in_progress` with no verdict (interrupted) | `/feature-review <slug>` again |
| Load test `in_progress` (interrupted) or `stale` | `/feature-loadtest <slug>`: re-run, or re-confirm with a reason |
| Load test `changes_requested`, fix tasks done | `/feature-loadtest <slug>` again, to confirm the fix changed the behaviour |
| Execution `done`, review not started, or NO-GO fixes done | `/feature-review <slug>`. If the HLD has performance targets and the load test is `not_started`, also offer `/feature-loadtest <slug>` first (optional) |
| Review GO | raise the PR/MR (`git-host.sh pr-command`), then `/feature-close` after the merge |
| Small change / bug fix | `/small-change <slug>` or `/fix-bug <id>`, resuming at the step found in §4 |

## 6. Confirm with the user

Show a summary of at most 8 lines: the work and branch, where it stopped (name the task,
stage or section), uncommitted changes by group, anything blocked or stale, the last commit,
and the proposed next step. Then ask only the questions that apply (from `questions.md`):

- several `in_progress` tasks → which one to resume;
- **other** uncommitted changes → part of this work, unrelated (leave them), or the user
  will deal with them first;
- `blocked` tasks → has the decision been made, and what is it;
- anything done outside featuretale since the last session (commits by hand, decisions in a
  meeting, a changed requirement)? A changed requirement → `/feature-change` instead;
- the next step: the proposal (Recommended), a sensible alternative, or "stop here".

## 7. Hand off

On yes, load the chosen skill with the Skill tool and pass the slug and task id as its
arguments, plus a one-line resume note with what the interview established (e.g. "resume
T3: tests written, code half done; README.md change is unrelated, leave it; decision for
T5: use soft delete"). That skill runs its own gates and steps as usual. `/feature-close`
can't be loaded this way: tell the user to type it.
