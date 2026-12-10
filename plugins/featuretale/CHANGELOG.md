# Changelog

All notable changes to the featuretale plugin. Versions follow [Semantic Versioning](https://semver.org):
MAJOR for breaking changes to the tracker format, file layout or skill names; MINOR for new
skills or stages; PATCH for prompt and script fixes. Teams can pin a version and upgrade on
purpose.

## [0.3.0] - 2026-12-10

Work picks up where it stopped, even in a new session.

### Added

- `/feature-continue`: finds the feature, small change or bug fix you were on (argument,
  current branch, or a list of unfinished work), works out where it stopped (stage, an
  interrupted `in_progress` task, blocked tasks, uncommitted changes, stale docs, NO-GO
  fixes), shows a short summary, and hands off to the right skill with that context. It
  responds to "continue", "resume" and "where was I".

### Changed

- `/feature-build` resumes an interrupted task instead of skipping it: it keeps the work
  already done, uses the task's logged baseline, finds the step reached from the task's
  tests, and continues from there (§3a). Uncommitted changes in that task's files are no
  longer treated as a dirty tree. Each task's baseline is now logged in the tracker.
- Blocked tasks resume once the decision is given; the decision is logged.
- `/small-change` and `/fix-bug` resume at the first unfinished task or step, keeping
  uncommitted work.
- `/feature-status` points to `/feature-continue` when a task or doc is mid-way.
- Routing (§12): "continue", "resume" and "where was I" go to `/feature-continue`.

## [0.2.0] - 2026-12-10

Claude can now pick the right featuretale skill from a plain request, without a slash
command, and asks before starting it.

### Added

- Automatic routing (conventions §12). Every skill except `/feature-close` can be started
  by Claude when a request matches. Before starting, it checks the repo is set up, reads
  the `auto_invoke` setting, classifies the request (status, continue the current feature,
  change to an approved doc, bug, idea, small change or full feature, with a sizing rule
  for small vs full) and asks one question with the recommended skill, the nearest
  alternative, and "just do it directly". Questions and trivial edits are left alone.
- `auto_invoke: confirm | suggest | off` in `_project.md` (default `confirm`), asked by
  `/flow-setup` and validated by `profile-check.sh`.

### Changed

- Skill descriptions rewritten as triggers: what the skill does, the requests it fits,
  and which skill to use instead for near misses.
- The optional `CLAUDE.md` snippet lists the routing, so it applies in any session.
- A skill started from a request treats what the user already said as the first answers.

## [0.1.0] - 2026-12-10

First public release.

### Skills

- Feature flow: `/feature-idea` (optional brainstorm into `_ideas/<slug>/idea.md`),
  `/feature-brd`, `/feature-hld`, `/feature-lld` (with impact map), `/feature-plan`,
  `/feature-build` (test-first, baseline + regression, one commit per task),
  `/feature-review` (GO / NO-GO via the independent `feature-reviewer` subagent).
- Supporting: `/flow-setup` (project profile), `/feature-status`, `/feature-change`
  (controlled changes to approved docs), `/feature-close`.
- Lighter tracks: `/small-change` (one mini-spec with Contract and Concerns sections for
  API and data changes) and `/fix-bug` (failing `BUG-<id>` test first).

### Gates and scripts

- Stage gating with logged overrides, human approval with self-approval marked, stale
  marking when an approved doc changes.
- `tracker.sh` (the only writer of tracker status), `find-features.sh` (local and remote
  `feature/*` branches), `git-host.sh` (GitHub/GitLab → gh/glab, PR/MR),
  `check-branch.sh` (branch and slug rules).
- `changed-coverage.sh` (changed-line coverage from `git diff` + lcov),
  `ac-coverage.sh` (a named test for every `AC-n`), `profile-check.sh` (profile drift).
- Every gate reports PASS, FAIL or NOT-EVALUATED; a GO with unevaluated gates says so and
  each one is accepted by name.
- Team template overrides via `architectures/_templates/`.
- Fixture repo and script test suite under `tests/`.
