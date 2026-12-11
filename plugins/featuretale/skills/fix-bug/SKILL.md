---
name: fix-bug
description: "featuretale bug-fix track: reproduce the defect, write a failing BUG-<id> test, find the root cause, fix it, run the regression check, and record it in architectures/bugfixes/<id>-<slug>/bugfix.md on branch bugfix/<id>-<slug>. Use when existing behaviour is wrong: the user reports a bug, error, crash, regression or stack trace ('X is broken', 'getting a 500 when...', 'this used to work'). Not for new behaviour (small-change), or for a test failing during a feature build."
argument-hint: "[bug id] [short description]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - Bash
---

# /fix-bug: reproduce → failing test → root cause → fix → regression check

**Writes:** `architectures/bugfixes/<id>-<slug>/bugfix.md`, branch `bugfix/<id>-<slug>`.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it (§10 for tests).
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop).
3. Bug id: from `$ARGUMENTS` or ask (ticket key like `PROJ-123`, or an issue number). Slug:
   2–6 words from the description, validated with `check-branch.sh --slug <slug> --kind bugfix`.
4. If the folder exists, show `bugfix.md` status and offer to resume at the first step
   without a recorded result: reproduced → failing test (before output) → root cause →
   baseline → fix → verify. Keep uncommitted changes; never discard them without a yes.
5. Ask to create `bugfix/<id>-<slug>` from the base branch (`git-host.sh base`); clean tree only.

## 2. Interview (one round, skip what the ticket already says)

- ★ What happens, and what should happen instead?
- ★ Steps to reproduce, environment/version, and how often it happens?
- Logs, stack traces, screenshots, affected users? When did it start (a release, a commit)?
- Severity and any deadline?

## 3. Work the bug, in order

1. **Reproduce:** use `architectures/_service.md` (conventions §15) to see the dependencies
   and stores on the failing path, then find the code path (Grep, logs, `git log -S`/`git log -- <file>` around
   when it started). Reproduce locally or in a test. If you can't reproduce it, record what
   you tried and ask. **Don't fix what you can't reproduce.**
2. **Failing test first:** write a test named `BUG-<id>: <short behaviour>` that fails
   because of the bug. Run it and record the failure output. Commit nothing yet.
3. **Root cause:** explain why it happens (not just where), and since when, if known. Check
   whether the same pattern exists elsewhere (Grep) and list those places. Fixing them is
   out of scope unless the user agrees.
4. **Baseline:** run the existing tests for the touched components (stop on red baseline).
5. **Fix:** the smallest change that addresses the root cause. No unrelated refactors. Reuse
   existing constants and helpers, name what you add after its responsibility, and update
   an existing comment in place if the fix changes what its block does, never adding a
   "fixed BUG-<id>" note (conventions §13); run `code-check.sh comments --worktree` and fix
   what it lists. A bug fix is the most common place for a history comment ("fix for
   the timeout bug"): the commit message says that, the comment says why the code is as it
   is, or nothing. If the fix pushes a function above
   `complexity_max`, split that function, and run `code-check.sh complexity --worktree`.
6. **Verify:** the `BUG-<id>` test passes (`${CLAUDE_PLUGIN_ROOT}/scripts/ac-coverage.sh --bug <id>`
   confirms it is named correctly); rerun the baseline (no regressions; never edit an
   existing test to pass without asking); run lint; run the full suite once; run
   `cmd_coverage` and `${CLAUDE_PLUGIN_ROOT}/scripts/changed-coverage.sh` and record the
   result (PASS / FAIL / NOT-EVALUATED).
7. **Commit:** `fix(<id>): <title>` with the test and the fix together.

Stop rules: the fix fails twice, or the root cause needs a design change → stop, record it
in `bugfix.md`, and ask (a design change may need `/feature-brd` or `/feature-change`).

## 4. Record

Fill `architectures/_templates/bugfix.md` or `${CLAUDE_SKILL_DIR}/template.md` with: symptom, repro
steps, failing test (before/after output), root cause, fix, regression results, similar
spots found, AI suggestions (3–5: hardening, monitoring, tests to add; accept / reject / later).
Set `status: fixed` and commit `docs(<id>): bugfix record`. If the fix changed an exposed
API or event, a dependency (e.g. added a timeout or a retry) or a store, update the row in
`architectures/_service.md` in the same commit (conventions §15).

## 5. Review

Run **`/feature-review`** on this branch. It applies the `bugfix/*` branch rule and checks
against `bugfix.md`.
