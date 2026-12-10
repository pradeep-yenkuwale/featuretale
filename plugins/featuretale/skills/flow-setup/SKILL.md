---
name: flow-setup
description: "Set up featuretale in a repository: detect the stack, build/test/lint/coverage commands, base branch and git host, and write architectures/_project.md, the profile every featuretale skill reads. Use when the user asks to set up, install, configure or initialise featuretale or the delivery flow in this repo, or when a featuretale skill reports that the profile is missing or out of date. Re-run with --refresh after big build or CI changes."
argument-hint: "[--refresh]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - Bash(git status *)
  - Bash(git remote *)
  - Bash(git branch *)
  - Bash(git symbolic-ref *)
  - Bash(git rev-parse *)
  - Bash(git log *)
  - Bash(git add *)
  - Bash(git commit *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /flow-setup: write the project profile

You are setting up featuretale in this repository. Output: `architectures/_project.md`.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. If `architectures/_project.md` already exists, run
   `${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh` and show its warnings, the `updated:` date
   and key values, then ask: **refresh** (re-detect and show a diff), **edit** (change named
   values only) or **stop**. With `$ARGUMENTS` = `--refresh`, go straight to refresh.
   A refresh keeps the user's earlier answers, adds keys the current template has and the
   profile lacks (e.g. `coverage_detail`, `ac_test_level`), and sets
   `featuretale_version` to the installed version.

## 2. Detect (read before asking)

Look, don't guess. For each value, note the file that proves it.

- **Stack and package manager:** `package.json` + lockfile, `pubspec.yaml`, `go.mod`,
  `pyproject.toml` / `requirements*.txt`, `pom.xml` / `build.gradle*`, `Cargo.toml`,
  `*.csproj`, `Gemfile`, `composer.json`. Monorepo? Check workspaces and `apps/`, `packages/`,
  `services/`.
- **Commands:** scripts in `package.json`, `Makefile`, `justfile`, `Taskfile.yml`,
  `tox.ini`, `noxfile.py`, CI files (`.gitlab-ci.yml`, `.github/workflows/*.yml`), README.
  Prefer the commands CI runs.
- **Test runner and coverage:** jest/vitest config, `pytest.ini`/`pyproject` (pytest-cov),
  `go test -cover`, `flutter test --coverage`, `nyc`, `c8`. Coverage must produce **per-line
  data in lcov format** (`DA:` records), because the changed-line gate needs line numbers.
  Summary-only reporters (`json-summary`, `text-summary`) can't measure it. Use the
  reporter examples in the template to build `cmd_coverage` and `coverage_detail`.
- **AC test level:** what kind of test can this repo actually run as evidence for an
  acceptance criterion? Look at the e2e/integration setup (does it need a running app,
  containers, secrets?) and at rules in `CLAUDE.md`/CONTRIBUTING (e.g. "unit specs must not
  reach the DB"). Propose `e2e`, `integration` or `unit-mocked` with that evidence.
- **Lint/format:** eslint, prettier, ruff, black, golangci-lint, `analysis_options.yaml`.
- **Git:** `git remote get-url origin`, `${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh info`,
  `git symbolic-ref --short refs/remotes/origin/HEAD`, local branches.
- **Layout:** top-level source folders, main modules (name + one-line purpose from their
  README/index/module file), where tests live, notable patterns (DI, repositories,
  events, DTO validation). Max ~15 modules; group the rest.
- **Existing `architectures/`:** list feature folders already present.

## 3. Interview

Show what you detected as a compact table, then ask (rounds of ≤ 4, suggested answers
pre-filled from detection):

- ★ Base branch for feature branches and diffs? (default: detected origin HEAD, else `main`)
- ★ Are these the right install / build / test / single-file test / lint / coverage
  commands? (ask only for the ones you could not detect or that look ambiguous)
- ★ Coverage gates: keep 100% of AC tested and ≥ 90% changed-line coverage?
- ★ AC test level: which tests count as evidence for an acceptance criterion here,
  `e2e`, `integration` or `unit-mocked`? (suggest the detected level with its evidence)
- Git host override, if the remote is neither GitHub nor GitLab (self-hosted).
- Commit convention, if the log shows one different from `feat(<slug>): <task-id> <title>`.
- When someone asks for work without typing a command, should Claude offer the matching
  featuretale skill? `confirm` (ask first, default), `suggest` (name the command only) or
  `off`. Stored as `auto_invoke`.
- May I run the test and lint commands once now to verify them? (they can be slow)

If the user agrees to verification, run each command once and record `yes` or
`failed: <short reason>` in the Verified column. Never "fix" the repo here.

**Coverage verification (always ask, it decides whether the coverage gate can work):** run
`cmd_coverage` once, then check that `coverage_detail` exists and contains `DA:` lines.
Record `coverage_verified: yes`, or `no: <reason>`. If per-line data can't be produced,
set `coverage_detail: ""` and say plainly in the profile that the changed-line gate will
report NOT-EVALUATED. Don't write a gate as if it will be measured when it won't be.

## 4. Produce

1. Start from `architectures/_templates/_project.md` if it exists, else
   `${CLAUDE_SKILL_DIR}/template.md`.
2. Fill every `{{...}}`. Detected values cite their evidence file. Unknown values are
   `""` in the front matter and listed under **Assumptions and open questions**.
   Keep the front matter one `key: value` per line (scripts parse it). Remove the
   `# e.g.` comment lines for reporters you didn't use. Set `featuretale_version` to the
   installed version (`version` in `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`).
3. Write `architectures/_project.md`, then run `${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh`
   and fix anything it warns about (e.g. leftover `{{...}}`).
4. Write only inside this repo. Don't create or edit files in the plugin's folder or any
   other repository. Feedback about featuretale itself goes in your summary to the user.

## 5. Optional team setup (ask once, each defaults to "no")

- **CLAUDE.md note:** append `${CLAUDE_SKILL_DIR}/claude-md-snippet.md` to the repo's
  `CLAUDE.md` (create it if missing), so normal sessions know about `architectures/` and
  the tracker even when no skill is running.
- **Project-scope plugin:** show the `.claude/settings.json` snippet from the plugin
  README (`extraKnownMarketplaces` + `enabledPlugins`) and offer to add it. Merge into an
  existing file; never overwrite other keys.

## 6. Hand off

1. Show a 5-line summary: stack, test command, base branch, host (PR or MR), gates.
2. Ask whether to commit: `chore(featuretale): add project profile`. `_project.md` belongs on
   the base branch; if the current branch is not the base branch, say so and let the user
   choose. Never push.
3. Next step: `/feature-brd <feature name>` to start a feature, `/small-change` for a
   1–3 day enhancement, or `/fix-bug` for a defect.
