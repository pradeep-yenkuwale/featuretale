---
name: flow-setup
description: "Set up featuretale in a repository: detect the stack, build/test/lint/coverage commands, base branch and git host, and write architectures/_project.md (the profile every featuretale skill reads) and architectures/_service.md (what the service is for, its APIs, dependencies and data). Use when the user asks to set up, install, configure or initialise featuretale or the delivery flow in this repo, or when a featuretale skill reports that the profile is missing or out of date. Re-run with --refresh after big build or CI changes."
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

You are setting up featuretale in this repository. Output: `architectures/_project.md`
(settings the skills and scripts read) and `architectures/_service.md` (the service
context: a map of what this service does, exposes, depends on and owns; conventions §15).

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. If `architectures/_project.md` already exists, run
   `${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh` and show its warnings, the `updated:` date
   and key values, then ask: **refresh** (re-detect and show a diff), **edit** (change named
   values only) or **stop**. With `$ARGUMENTS` = `--refresh`, go straight to refresh.
   A refresh keeps the user's earlier answers, adds keys the current template has and the
   profile lacks (e.g. `coverage_detail`, `ac_test_level`), and sets
   `featuretale_version` to the installed version. It also creates `_service.md` if it is
   missing, or re-checks it against the code if it exists (§4a).

## 2. Detect (read before asking)

Look, don't guess. For each value, note the file that proves it.

- **Stack and package manager:** `package.json` + lockfile, `pubspec.yaml`, `go.mod`,
  `pyproject.toml` / `requirements*.txt`, `pom.xml` / `build.gradle*`, `Cargo.toml`,
  `*.csproj`, `Gemfile`, `composer.json`. Monorepo? Check workspaces and `apps/`, `packages/`,
  `services/`.
- **Commands:** scripts in `package.json`, `Makefile`, `justfile`, `Taskfile.yml`,
  `tox.ini`, `noxfile.py`, CI files (`.gitlab-ci.yml`, `.github/workflows/*.yml`), README.
  Prefer the commands CI runs.
- **Test runner and coverage:** whatever the stack uses: jest/vitest/c8, pytest(-cov),
  JUnit + JaCoCo (Maven/Gradle), xUnit/NUnit + coverlet, `go test`, `cargo test` +
  llvm-cov, RSpec/minitest + simplecov, PHPUnit, XCTest, `flutter test`. Coverage must
  produce **per-line data** in one of the three formats the gate reads: **lcov**,
  **Cobertura XML** or **JaCoCo XML**. Summary-only reports (`json-summary`,
  `text-summary`, HTML) can't measure it. Use the template's examples for the stack to
  build `cmd_coverage` and `coverage_detail`.
- **Unknown or mixed stack:** if the repo uses something not listed anywhere here, don't
  force it into a JavaScript shape. Read its build files and CI, propose commands with the
  evidence, and ask. A monorepo with several stacks gets the commands CI runs at the root,
  or one profile per app folder if CI does that.
- **AC test level:** what kind of test can this repo actually run as evidence for an
  acceptance criterion? Look at the e2e/integration setup (does it need a running app,
  containers, secrets?) and at rules in `CLAUDE.md`/CONTRIBUTING (e.g. "unit specs must not
  reach the DB"). Propose `e2e`, `integration` or `unit-mocked` with that evidence.
- **Lint/format:** eslint, prettier, ruff, black, golangci-lint, `analysis_options.yaml`.
- **Shared code (`shared_paths`):** folders that hold constants/enums, utilities/helpers and
  common services (e.g. `src/common/`, `shared/`, `lib/utils/`, `core/`). List what exists;
  if nothing does, leave it empty and say so.
- **UI (`ui_paths`, `design_system`, `cmd_a11y`):** screen and component folders (React/Vue/
  Angular components and pages, Flutter `lib/` screens and widgets, SwiftUI views, Android
  layouts or Compose, server templates), the component library and design tokens (theme
  files, Tailwind config, Storybook), and an accessibility check (jest-axe, axe/pa11y,
  eslint-plugin-jsx-a11y, Flutter's accessibility guideline tests). Backend-only repo →
  leave all three empty and say so.
- **Complexity (`cmd_complexity`, `complexity_max`, `complexity_match`):** an existing
  complexity rule (ESLint `complexity`, flake8 C901, gocyclo, a metrics plugin) and its
  limit. Build the command from the template examples so it runs on `<files>` and exits
  non-zero over `<max>`. If the developer uses an editor extension such as CodeMetrics,
  that can't run in a terminal: use the CLI tool for the stack at the same limit, and note
  that its scores can differ slightly from the extension's.
- **Circular dependencies (`cmd_dep_check`):** madge (JS/TS), import-linter (Python), or
  nothing needed for Go (it refuses import cycles at compile time). Dart allows import
  cycles, so a Dart repo needs a tool too.
- **Load tests (optional, `cmd_loadtest`):** existing k6 scripts, `*.jmx` (JMeter),
  `locustfile.py`, Gatling simulations, vegeta targets or Artillery yaml, and how CI runs
  them. Build the command from the template examples so it writes per-request results to
  `<results>`. Nothing found → leave `cmd_loadtest: ""`; `/feature-loadtest` sets it up when
  it is first needed. Keep `loadtest_hosts` to local hosts unless the user names a
  non-production environment.
- **Git:** `git remote get-url origin`, `${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh info`,
  `git symbolic-ref --short refs/remotes/origin/HEAD`, local branches.
- **Layout:** top-level source folders, main modules (name + one-line purpose from their
  README/index/module file), where tests live, notable patterns (DI, repositories,
  events, DTO validation). Max ~15 modules; group the rest.
- **Naming and comment style** (from a few representative files per language): casing
  for functions, variables, types, constants and files; the casing of JSON keys and
  database columns; the doc-comment format and whether it uses `@param`/`@returns` tags.
  Record it under "Conventions found in the code"; conventions §13 uses it for every
  name and comment the flow writes.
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
- Maximum complexity for a function, method or block? (suggest `10`; `5` for strict teams,
  e.g. CodeMetrics users) and the command that measures it (suggest the detected one).
- Where do shared constants, utilities and common services live (`shared_paths`)? And how
  should circular dependencies be checked (`cmd_dep_check`)?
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

**Complexity and dependency checks (ask before running):** run `cmd_complexity` once with
`<files>` set to two or three real source files and `<max>` to the chosen limit. Check that
it runs, that its output lines contain the file paths (e.g. ESLint needs `--format unix`),
and that it exits non-zero when something is over the limit. If the command also reports
unrelated problems, set `complexity_match` (e.g. `complexity`). Run `cmd_dep_check` once
the same way, and make sure it can actually fail: a tool that parses nothing (e.g. ESLint
`import/no-cycle` without `import/parsers` set for TypeScript) exits 0 on a real cycle. If
the user agrees, prove it with two throwaway files that import each other, then delete
them; otherwise say it is unverified. A command that doesn't work is left `""`, and its gate reports NOT-EVALUATED.

**No tool found (ask once, don't decide for the user).** If the repo has no complexity tool,
or no circular-dependency tool where one is needed, ask with options, recommended first:

- **Use what's already there** (only when it exists): e.g. ESLint's built-in `complexity`
  rule when ESLint is already a dev dependency. Nothing to install.
- **Add a dev dependency** for the stack (e.g. `flake8`, `gocyclo`, `madge`,
  `import-linter`): show the exact change (package file, command) and add it only on yes.
  Never install anything without that yes.
- **Leave it unmeasured:** keep the key `""`; the gate reports NOT-EVALUATED with a reason,
  and the rule still guides how code is written.

Record the answer in the profile's *Assumptions and open questions* if it is "leave it".

## 3a. Service context (`_service.md`)

Build it from the code; every row cites `file:line`. In a monorepo, one section per
service (or `_service.<name>.md` per service if the user prefers).

1. **Exposes:** route and controller definitions, gRPC services, GraphQL schemas, published
   events and topics, webhooks sent, scheduled jobs, CLI commands.
2. **Depends on:** HTTP/gRPC clients and the config keys holding their base URLs, SDKs of
   external providers (payments, email, push, storage, auth), consumed queues and topics,
   other services' databases or caches it reads. Note timeout and retry settings, or
   "not set".
3. **Owns data:** migrations, schemas, ORM models, cache key prefixes, buckets, with
   retention, TTL, soft delete and tenancy where the code shows them.
4. **Runtime:** entry points (server, consumers, jobs), env var **names** (never values),
   deployment files.
5. **Ask what the code can't show** (one round, suggested answers pre-filled): what the
   service is responsible for and what it is not (which neighbour owns that); known
   consumers of each exposed API or event; anything found but unclassified (internal or
   external?). Skipped answers go under *Open questions*, never guessed.

**Refresh:** keep the user's earlier answers (responsibilities, consumers), re-detect the
rest, show the diff (rows added, removed, changed evidence) and ask before writing. Rows
whose evidence no longer exists are removed only after a yes.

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
4. Write `architectures/_service.md` from `architectures/_templates/_service.md` if it
   exists, else `${CLAUDE_SKILL_DIR}/service-template.md`: facts with evidence only, one
   row per item sorted by name (fewer merge conflicts), under ~150 lines (group minor
   items). Set `updated:` to today and `featuretale_version` to the installed version.
   Run `profile-check.sh` again: it checks the evidence paths exist.
5. Write only inside this repo. Don't create or edit files in the plugin's folder or any
   other repository. Feedback about featuretale itself goes in your summary to the user.

## 5. Optional team setup (ask once, each defaults to "no")

- **CLAUDE.md note:** append `${CLAUDE_SKILL_DIR}/claude-md-snippet.md` to the repo's
  `CLAUDE.md` (create it if missing), so normal sessions know about `architectures/`, the
  tracker and the naming and comment rules even when no skill is running. On a refresh,
  if `CLAUDE.md` already has a "Delivery flow (featuretale)" section from an older
  version, show the diff and offer to replace that section only.
- **Project-scope plugin:** show the `.claude/settings.json` snippet from the plugin
  README (`extraKnownMarketplaces` + `enabledPlugins`) and offer to add it. Merge into an
  existing file; never overwrite other keys.

## 6. Hand off

1. Show a 5-line summary: stack, test command, base branch, host (PR or MR), gates.
2. Ask whether to commit: `chore(featuretale): add project profile and service context`.
   `_project.md` and `_service.md` belong on
   the base branch; if the current branch is not the base branch, say so and let the user
   choose. Never push.
3. Next step: `/feature-brd <feature name>` to start a feature, `/small-change` for a
   1–3 day enhancement, or `/fix-bug` for a defect.
