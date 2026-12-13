---
name: small-change
description: "featuretale track for a contained enhancement (about 1-3 days, no new service, no new data store, no other team): one mini-spec (problem, acceptance criteria, API contract and concerns, impact map, tasks) on feature/<slug>, then a test-first build and the same review. Use when the user asks to add or change one specific behaviour: an endpoint, field, validation, screen, option, flag or rule ('add an endpoint to...', 'let users...', 'make X also...'). Not for defects (fix-bug), large features (feature-brd) or trivial edits such as typos, renames or formatting."
argument-hint: "[change description or slug]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - Bash
---

# /small-change: mini-spec, test-first build, review

**Use for:** enhancements of about 1–3 days with no new service, no new data store and no
cross-team dependency. If the interview shows it is bigger, stop and recommend `/feature-brd`.
**Writes:** `architectures/small-changes/<slug>/mini-spec.md`, branch `feature/<slug>`.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it (§10 for tests).
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop).
3. Slug: propose from `$ARGUMENTS` (kebab-case, 3–5 words), validate with
   `check-branch.sh --slug <slug> --kind small-change`, confirm. If the mini-spec already
   exists, show its `status:` and offer to resume: `draft` → continue the interview or
   approval; `approved` → build from the first unticked task. A task with uncommitted
   changes in its files was interrupted: resume it with `/feature-build` §3a rules (logged
   baseline in the mini-spec Log, step reached from its tests, never discard changes).
   Record each task's baseline in the mini-spec Log.
4. Ask to create `feature/<slug>` from the base branch (`git-host.sh base`); clean tree only.

## 2. Interview (one or two rounds)

- ★ What is the problem or request, and who asked for it?
- ★ Acceptance criteria (Given/When/Then, ids `AC-1`...)? Propose a draft.
- ★ What is explicitly out of scope?
- Any flag, migration or config change? (any "yes" that means a new service or data store → recommend the full flow)

**API and data concerns.** Before asking, read the code to see whether the change adds or
changes an endpoint, a message/event, or stored data. If it does, ask one more round
(≤ 4 questions at a time, suggested answers taken from the existing code: the auth guard
other endpoints use, the error format, the response envelope, existing events):

- ★ **Authorization:** who may call it (admin, the user on their own record, an internal
  service)? What happens when someone else tries?
- ★ **Contract:** method and path, request body, success response, and each error case
  with its status code, in the service's existing error format.
- ★ **Validation and idempotency:** which inputs are rejected? What happens when the
  request changes nothing (e.g. the value is already set): 200, 204 or 409?
- ★ **Side effects:** must anything else happen: revoke sessions or tokens, invalidate
  caches, publish an event, notify someone? Who consumes it? (Check the consumers listed
  in `architectures/_service.md` first.)
- **Audit and observability:** record who changed what and when? Logs or metrics?
- **Compatibility:** existing readers of the data and existing API clients: does anything
  they rely on change?

If a side effect needs another team to change their code, a new store (for example a
full history table), or a cascade across services, the change is not small: stop and
recommend `/feature-brd`.

## 3. Mini-spec

1. Read `architectures/_service.md` (conventions §15) and the code that will change; build
   a short **impact map** (callers and known consumers, existing tests, risk), as in
   `/feature-lld` §3.
2. Fill `architectures/_templates/mini-spec.md` or `${CLAUDE_SKILL_DIR}/template.md`: problem,
   AC, scope out, **contract**, **concerns**, impact map, tasks (tests first, each with a
   verify command), assumptions, AI suggestions (3–5; accept / reject / later).
3. **Contract and concerns.** For an API or data change, fill the Contract section and
   give every Concerns row a decision or `n/a — <why>`. A blank row is not allowed;
   unanswered ones go under Assumptions for the approver to confirm. Every decision that
   changes behaviour (a 403 for other users, a 409 on no-op, a revoked session) gets an
   `AC-n`, so it is tested. With no API or data change, write `n/a — <why>` under Contract
   and reduce Concerns to a single `n/a` line.
4. **UI.** If the change adds or changes anything people see (conventions §17), fill the
   UI section: the screens touched, every state (default, loading, empty, error...), the
   exact copy, the components reused, accessibility, and `UX-n` criteria (tested like
   ACs). A new screen or a changed flow gets a low-fi mockup in
   `architectures/small-changes/<slug>/ux/` from the wireframe template. A new screen
   that changes navigation is beyond a small change: suggest `/feature-brd`. No UI →
   `n/a — <why>`.
5. Ask: **"Approve this mini-spec as final? (yes / changes)"** and who approves. On yes set
   `status: approved` and `approved_by:` in its front matter (`self_approved: true` if
   author), commit `docs(<slug>): mini-spec approved`.

## 4. Build (same rules as /feature-build)

**Comment check** (conventions §13), for every comment you add or change:
no comment on a single enum member, map/object entry or list item (one line above the
whole declaration if they share a reason, or a named constant); 1–3 lines, only where a
reader would otherwise miss a fact; no history, task ids, naming stories or "same as
above"; edit an existing comment in place, never stack a new one on it; facts about
other services go in `_service.md`. The file's existing habit doesn't count: if it
comments every line, don't copy it.

For each task: baseline tests for touched code (stop on red) → write failing tests, run
them, and log `<Tn> red: <tests> failing (<reason>)` in the mini-spec Log before any code
(conventions §10) → reuse check (conventions §13: existing constants, helpers, services in
`shared_paths`) → implement
→ verify → rerun baseline (no regressions; never edit existing tests to pass without asking)
→ refactor (constants, duplication, names and comments per conventions §13,
`code-check.sh complexity --worktree`, `deps --worktree` and `comments --worktree`) → lint → commit `feat(<slug>): <Tn> <title>` → tick the task in the mini-spec with the SHA.
Stop rules: tests fail twice, or the change outgrows the mini-spec → mark the task
blocked with a reason and ask. When all tasks are done, run the full suite, `cmd_coverage`,
`${CLAUDE_PLUGIN_ROOT}/scripts/changed-coverage.sh` and
`${CLAUDE_PLUGIN_ROOT}/scripts/ac-coverage.sh architectures/small-changes/<slug>/mini-spec.md`,
report each as PASS / FAIL / NOT-EVALUATED, and set `status: built`. If the change added,
changed or removed an exposed API or event, a dependency or a store, update
`architectures/_service.md` in this branch (conventions §15) and commit
`docs(<slug>): update service context`. AC tests use the
`ac_test_level` from `_project.md`.

## 5. Review

Run **`/feature-review`** on this branch. It detects the small change and checks it against
`mini-spec.md`.
