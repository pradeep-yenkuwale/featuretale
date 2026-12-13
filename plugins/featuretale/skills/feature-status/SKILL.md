---
name: feature-status
description: "Read-only featuretale status: every feature on local and remote feature/* branches with its stage, task progress, blockers, stale docs and the next command, or one feature in detail. Use when the user asks where things stand: 'status', 'what's in progress', 'where are we on X', 'what's next', 'what's blocked'."
argument-hint: "[feature-slug] [--fetch]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Bash(git status *)
  - Bash(git branch *)
  - Bash(git show *)
  - Bash(git log *)
  - Bash(git rev-parse *)
  - Bash(git for-each-ref *)
  - Bash(git fetch *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-status: where every feature stands

**Started automatically?** If the user did not type this command, follow conventions §12.1 (repo check) only; this skill is read-only and runs without asking.

**Read-only.** Never edit files, switch branches, or change the tracker.

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` (sections 1–3).
2. If `architectures/_project.md` is missing, mention that `/flow-setup` hasn't been run, but
   still show what you can.
3. Run `${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh` (add `--fetch` only if `$ARGUMENTS`
   contains `--fetch`; it contacts the remote). Add `--slug <slug>` if a slug was given.

## No slug: overview

Show one table, sorted by stage (review → loadtest → execution → plan → lld → hld → ux → brd → done):

| Feature | Stage | Tasks | Blocked | Stale | Branch | Next step |
| --- | --- | --- | --- | --- | --- | --- |

- **Next step** is the command that moves it forward (e.g. `/feature-ux <slug>` after the
  BRD when the feature has UI, `/feature-lld <slug>`,
  `/feature-build <slug>`, `/feature-review <slug>`, "raise MR", `/feature-close <slug>`).
  If a task is `in_progress` (interrupted) or a stage doc is mid-draft, it is
  `/feature-continue <slug>` with the task or stage named. After execution is `done`, the
  next step is `/feature-review <slug>`, with "(optional: `/feature-loadtest`)" when the
  load test is `not_started`; a load test `in_progress`, `changes_requested` or `stale`
  blocks the review, so the next step is `/feature-loadtest <slug>`.
- Below the table, list blocked tasks and stale stages that need someone, with the owner
  if known. Mention features that exist only on a remote branch.
- Also list open bug fixes: `check-branch.sh --list` rows of kind `bugfix`.

## With a slug: detail

Read the tracker from the right place (working tree if on that branch, else
`git show <branch>:architectures/<slug>/tracker.md`) and show:

1. Stage table: each stage with status, owner, approver (mark self-approvals), date. A
   `skipped` stage shows who decided and the reason from the log. The optional `loadtest`
   stage is shown between execution and review; when it has run, add the one-line
   behaviour summary from `loadtest.md` (e.g. "knee at ~120 users, recovered").
2. Tasks: `tracker.sh tasks -` on that content. Show done/total, in-progress, blocked with
   reasons, and the next unblocked task.
3. The last 10 entries of the Decisions & changes log, highlighting `OVERRIDE` lines.
4. Stale stages and which upstream change caused them.
5. Whether `review.md` exists and its verdict.
6. The single next command to run.

Keep it short. This is a dashboard, not a report.
