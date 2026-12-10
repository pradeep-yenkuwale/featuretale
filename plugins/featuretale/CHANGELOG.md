# Changelog

All notable changes to the featuretale plugin. Versions follow [Semantic Versioning](https://semver.org):
MAJOR for breaking changes to the tracker format, file layout or skill names; MINOR for new
skills or stages; PATCH for prompt and script fixes. Teams can pin a version and upgrade on
purpose.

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
