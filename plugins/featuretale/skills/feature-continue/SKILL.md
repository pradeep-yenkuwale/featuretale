---
name: feature-continue
description: "Pick up featuretale work where it stopped: find the feature, small change or bug fix you were on, work out exactly where it stopped (stage, interrupted or blocked task, uncommitted changes, stale docs, review fixes), show a short summary, and hand off to the right step with that context. Use when the user wants to carry on: 'continue', 'resume', 'pick up where I left off', 'carry on with X', 'what was I doing?', 'next step on X'. Read-only until the user confirms."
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
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-continue: resume where the work stopped

**Writes:** nothing itself. It works out where things stand and hands off to the skill that
does the next step. It never discards, stashes or commits changes.

**Started automatically?** If the user did not type this command, first follow conventions
§12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Find the work

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop) and run
   `profile-check.sh`; show its warnings.
3. Resolve what to continue, in this order:
   - a slug or branch in `$ARGUMENTS`;
   - the current branch, if `check-branch.sh` parses it as `feature/<slug>` or
     `bugfix/<id>-<slug>` and its docs exist;
   - otherwise list unfinished work: `find-features.sh` (features and small changes whose
     stage is not `done`) and `check-branch.sh --list` rows of kind `bugfix`. One item →
     propose it. Several → ask which, most recently committed first
     (`git log -1 --format=%cr <branch>`).
4. **Branch.** If the work is on another branch: `git status --porcelain` first. Uncommitted
   changes on the current branch belong to that branch's work; show them and ask before
   switching (`check-branch.sh --clean` must pass). Never stash or discard on your own.

## 2. Work out where it stopped (read only)

**Feature** (`architectures/<slug>/tracker.md`):

- `tracker.sh get <slug>`: `current_stage` and every stage status.
- `tracker.sh tasks <slug>`: tasks `in_progress` (interrupted), `blocked` (with reasons),
  next unblocked `todo`, done/total.
- `git status --porcelain` and `git diff --stat`: uncommitted changes, matched to the files
  of the `in_progress` task in `plan.md`.
- Last 5 tracker log lines (`tracker.md`, Decisions & changes) and `git log -5 --oneline`.
- `review.md` verdict if present (NO-GO → fix tasks `F<n>` are the work).

**Small change** (`architectures/small-changes/<slug>/mini-spec.md`): its `status:`, the
first unticked task, and uncommitted changes.

**Bug fix** (`architectures/bugfixes/<id>-<slug>/bugfix.md`): its `status:` and the first
section without a result (reproduced → failing test → root cause → fix → regression).

## 3. Decide the next step

| Where it stopped | Next step |
| --- | --- |
| A stage doc in `draft` / `in_review` / `changes_requested` | that stage's skill, resuming the draft (e.g. `/feature-hld <slug>`) |
| A stage `stale` | that stage's skill (re-confirmation, conventions §4.4) |
| Stage approved, next stage `not_started` | the next stage's skill |
| A task `in_progress` | `/feature-build <slug> <Tn>`: resume the interrupted task (its §3a) |
| Only `blocked` tasks | show each reason and the logged "decision needed"; ask for the decision, then `/feature-build <slug> <Tn>` |
| Tasks `todo`, none in progress | `/feature-build <slug> next` |
| All tasks done, execution not `done` | `/feature-build <slug>` finish step (§5) |
| Execution `done`, review not started, or NO-GO fixed | `/feature-review <slug>` |
| Review GO | raise the PR/MR (print the `git-host.sh pr-command`), then `/feature-close` after merge |
| Small change / bug fix | `/small-change <slug>` or `/fix-bug <id>`, resuming at the step found above |

## 4. Show and hand off

1. Show a summary of at most 8 lines: the work item and branch, where it stopped (name the
   task or section), uncommitted changes, anything blocked or stale, the last commit, and
   the next step.
2. Ask one question: the next step (Recommended), a sensible alternative (another task, or
   status only), and "stop here".
3. On yes, load the chosen skill with the Skill tool and pass the slug and task id as its
   arguments, plus a one-line resume note (e.g. "resume T3: tests written, code half done,
   2 files uncommitted"). That skill then runs its own gates and steps as usual.
