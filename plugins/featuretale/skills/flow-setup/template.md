---
# featuretale project profile. Scripts read the keys in this front matter; keep one key per line.
featuretale_version: 0.6.0
updated: {{date}}
base_branch: main
git_host: {{github|gitlab}}
remote: {{origin url}}
default_branch_prefix: feature/
commit_convention: "feat(<slug>): <task-id> <title>"
# When Claude may start featuretale skills from a plain request (no slash command):
#   confirm  ask first, with a "just do it directly" option (default)
#   suggest  name the matching command and wait
#   off      only when the user types the command
auto_invoke: confirm
# After each edit Claude makes, check the comments it added against the comment rules
# (conventions §13) and send rule breaks back to fix at once: on (default) | off
comment_hook: on
# Commands. Leave a value empty ("") if the repo has no such command; never guess.
# <path> and <files> are placeholders the skills substitute; never run them literally.
cmd_install: "{{e.g. npm ci}}"
cmd_build: "{{e.g. npm run build}}"
cmd_test: "{{e.g. npm test}}"
cmd_test_file: "{{e.g. npx jest <path>}}"
cmd_lint: "{{e.g. npm run lint}}"
# Coverage must produce PER-LINE data, or the changed-line gate can't be measured. Three
# formats are read (detected from the file): lcov, Cobertura XML, JaCoCo XML. Summary-only
# reports (json-summary, text-summary, HTML) can't be used.
#   js/ts:   npx jest --coverage --coverageReporters=lcov       -> coverage/lcov.info
#            npx vitest run --coverage --coverage.reporter=lcov  /  npx c8 --reporter=lcov npm test
#   python:  pytest --cov --cov-report=xml                       -> coverage.xml (Cobertura)
#   java/kotlin: JaCoCo report task (mvn jacoco:report / gradle jacocoTestReport) -> jacoco.xml
#   .net:    dotnet test --collect:"XPlat Code Coverage"         -> coverage.cobertura.xml
#   go:      go test -coverprofile=c.out ./... && gocover-cobertura < c.out > coverage.xml
#   rust:    cargo llvm-cov --lcov --output-path lcov.info
#   ruby:    simplecov with simplecov-lcov or simplecov-cobertura
#   php:     phpunit --coverage-cobertura coverage.xml
#   swift:   xcrun llvm-cov export -format=lcov ... > lcov.info
#   flutter: flutter test --coverage                             -> coverage/lcov.info
cmd_coverage: "{{e.g. npx jest --coverage --coverageReporters=lcov --coverageReporters=text-summary}}"
coverage_format: {{lcov | cobertura | jacoco}}
coverage_detail: "{{e.g. coverage/lcov.info; empty if per-line coverage is not available}}"
coverage_verified: "{{yes | no: reason}}"
# Which tests count as evidence for a BRD acceptance criterion in THIS repo:
#   e2e          tests drive the running app (HTTP/UI) end to end
#   integration  tests use real collaborators (DB, queue) via test containers or a test env
#   unit-mocked  unit tests with collaborators mocked (repos that can't run integration tests)
ac_test_level: {{e2e | integration | unit-mocked}}
ac_test_level_evidence: "{{why this level: e.g. 'test/ e2e needs a running app; unit specs must not reach DB/Redis/Kafka (CLAUDE.md)'}}"
# Optional: space-separated folders that hold tests (default: detected by name)
test_paths: ""
# Where shared code lives, so builds reuse it and put new shared pieces there (space-separated):
# constants/enums, utilities/helpers, common services. Empty if the repo has none yet.
shared_paths: "{{e.g. src/common/constants src/common/utils src/common/services}}"
# UI (read by /feature-ux and the review). Empty for repos with no UI.
# ui_paths: space-separated folders or globs holding UI code (screens, components, styles)
# design_system: where components and tokens live (paths), plus any Figma or Storybook link
# cmd_a11y: an accessibility check that exits non-zero on violations (axe, pa11y, lint rules)
ui_paths: "{{e.g. src/app src/components or lib/screens lib/widgets; empty if none}}"
design_system: "{{e.g. src/components/ui + src/theme/tokens.ts; Storybook at http://...}}"
cmd_a11y: ""
# Code complexity: the highest allowed complexity of any function, method or block.
# <files> = changed source files, <max> = complexity_max. The command must exit non-zero
# when something is over the limit. Leave "" if no tool is available (gate: NOT-EVALUATED).
#   js/ts:  npx eslint --format unix --rule 'complexity: [error, <max>]' <files>   (complexity_match: complexity)
#   python: flake8 --select C901 --max-complexity <max> <files>
#   go:     gocyclo -over <max> <files>
#   ruby:   rubocop --only Metrics/CyclomaticComplexity <files>   (Max in .rubocop.yml)
#   Tools whose limit lives in their config (set it to complexity_max, then verify):
#   java:   PMD CyclomaticComplexity rule      kotlin: detekt CyclomaticComplexMethod
#   swift:  swiftlint cyclomatic_complexity    php:    phpmd codesize ruleset
#   c#:     Roslyn analyzer CA1502             dart:   dart_code_linter cyclomatic-complexity
#   rust:   clippy cognitive_complexity (a related measure, not cyclomatic)
#   other:  any tool that prints file paths and exits non-zero over the limit
# complexity_match: only output lines matching this regex count (use it when the command
# also reports unrelated problems, e.g. ESLint with the project's other rules).
complexity_max: 10
cmd_complexity: "{{e.g. npx eslint --format unix --rule 'complexity: [error, <max>]' <files>}}"
complexity_match: ""
# Circular dependencies: must exit non-zero when it finds a cycle. Go rejects import
# cycles at compile time, so cmd_build covers it; leave "" there. Dart allows them: use a tool.
#   js/ts:  npx madge --circular --extensions ts,tsx,js src
#           (ESLint import/no-cycle only works with settings['import/parsers'] and a TS
#           resolver configured; without them it parses nothing and passes every cycle)
#   python: lint-imports        (import-linter contracts)
#   java/kotlin: an ArchUnit test (slices().should().beFreeOfCycles()) run on its own
#   .net:   a NetArchTest test run on its own
#   dart:   a cycle-checking tool (e.g. lakos); confirm it exits non-zero on a cycle
#   rust:   crates can't depend on each other in a cycle; modules can, and need a tool
# Verify it can fail: a dependency check that never reports a cycle proves nothing.
cmd_dep_check: "{{e.g. npx madge --circular --extensions ts src}}"
# Load tests (optional, /feature-loadtest). The command must write PER-REQUEST results to
# <results>; placeholders: <scenario> <target> <shape> <results> <max_users> (also exported as
# FT_SCENARIO FT_TARGET FT_SHAPE FT_RESULTS FT_MAX_USERS). Leave "" until a tool is chosen.
#   k6:     k6 run --out csv=<results> -e TARGET=<target> -e SHAPE=<shape> -e MAX_USERS=<max_users> <scenario>
#   jmeter: jmeter -n -t <scenario> -l <results> -Jtarget=<target> -Jshape=<shape> -Jmax_users=<max_users>
#   vegeta: sh <scenario>   (the script runs vegeta attack | vegeta encode --to csv > "$FT_RESULTS")
#   other:  any tool that writes the generic CSV: timestamp,latency_ms,ok,label,status,users
cmd_loadtest: ""
# Hosts a load test may target (space-separated; ".example.com" matches subdomains).
# Never production. Empty = localhost only.
loadtest_hosts: "localhost 127.0.0.1"
loadtest_max_users: 50
# Optional read-only command sampled during a run (every loadtest_monitor_every seconds),
# e.g. docker stats --no-stream --format "{{.Name}} {{.CPUPerc}} {{.MemUsage}}"
cmd_load_monitor: ""
loadtest_monitor_every: 5
# Gates used by /feature-review
gate_ac_tested: 100
gate_changed_line_coverage: 90
---

# Project profile: {{repo name}}

> Written by `/flow-setup` on {{date}}. Every featuretale skill reads this file first.
> Re-run `/flow-setup` after big changes (new service, new test runner, new base branch).

## Stack

| Area | Value | Evidence |
| --- | --- | --- |
| Languages | {{e.g. TypeScript 5.4}} | {{package.json}} |
| Frameworks | {{e.g. NestJS 10, Flutter 3.22}} | {{file}} |
| Package manager | {{npm / pnpm / pub / go mod}} | {{lockfile}} |
| Test runner | {{jest / pytest / flutter test}} | {{config file}} |
| Coverage tool | {{jest --coverage / pytest-cov / go test -cover}} | {{config}} |
| Lint / format | {{eslint + prettier}} | {{config}} |
| CI | {{.gitlab-ci.yml / .github/workflows}} | {{file}} |

## Commands

| Purpose | Command | Verified |
| --- | --- | --- |
| Install | `{{cmd_install}}` | {{yes / not run / failed: reason}} |
| Build | `{{cmd_build}}` | |
| Test (all) | `{{cmd_test}}` | |
| Test (one file) | `{{cmd_test_file}}` | |
| Lint | `{{cmd_lint}}` | |
| Coverage | `{{cmd_coverage}}` | |

## Git

- Host: {{GitHub / GitLab}}. Use **{{PR / MR}}** and `{{gh / glab}}`.
- Base branch: `{{main}}`. Feature branches: `feature/<slug>`. Bug fixes: `bugfix/<id>-<slug>`.
- Commit convention: {{convention}}.

## Layout and main modules

| Module / folder | Purpose | Tests live in |
| --- | --- | --- |
| {{src/auth}} | {{authentication, JWT}} | {{test/auth}} |

## Conventions found in the code

- {{e.g. DTO validation with class-validator; repositories in common/services}}
- {{e.g. one module per bounded context; events over Kafka}}
- Naming: {{e.g. TypeScript: camelCase functions and variables, PascalCase types, UPPER_SNAKE constants, kebab-case files; Python: snake_case; JSON keys camelCase; DB columns snake_case}}
- Comments: {{e.g. JSDoc on exported functions, description only, no @param tags / Google-style docstrings}}

## Coverage gates

- Acceptance criteria tested: **{{100}}%**. Every AC needs a test named `AC-<n>: ...` at
  level **{{ac_test_level}}** ({{evidence}}).
- Line coverage on changed code: **≥ {{90}}%**, measured by `changed-coverage.sh` from
  `{{coverage_detail}}` ({{lcov}}). Verified: {{yes / no: reason}}.
  If per-line coverage is not available, this gate reports **NOT-EVALUATED** in every review
  until it is. It is never silently passed.

## Assumptions and open questions

- {{anything flow-setup could not detect and the user skipped}}
