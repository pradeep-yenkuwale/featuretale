# featuretale

**Gated, test-first feature delivery for Claude Code.**

featuretale turns Claude Code into a disciplined delivery partner. It takes a feature from a
rough idea to a reviewed branch, one approved stage at a time, and writes the feature's
whole story into your repo: the requirements, the design, the plan, the decisions, and a
tracker that any developer or agent can pick up from.

```
idea → BRD → HLD → LLD → plan → test-first build → load test (optional) → independent review → close
```

## Why featuretale

AI coding agents are fast at writing code. On real features, speed isn't usually the
problem. These are:

| Without a process | With featuretale |
| --- | --- |
| The agent jumps straight to code from a one-line prompt and fills the gaps with guesses. | Each stage interviews the right person first. Anything nobody answered is listed as an assumption, never written as fact. |
| Requirements and design live in a chat that's gone tomorrow. | The BRD, design, plan and every decision are Markdown files in your repo, reviewed in the same PR/MR as the code. |
| A new session, or a teammate, starts from zero. | `tracker.md` records the stage, each task, and every decision and override. `/feature-continue` picks up exactly where the work stopped, even mid-task. |
| "Done, all tests pass" is the agent grading its own work. | Gates are measured by scripts: changed-line coverage, a named test for every acceptance criterion, a logged failing run before each task's code. A gate that can't be measured says NOT-EVALUATED instead of passing quietly. |
| Tests get written after the code, if at all. | Every task runs baseline, failing test, code, regression check, then one commit. Existing tests are never weakened to make them pass. |
| The same agent that wrote the code reviews it. | An independent reviewer subagent sees only the docs and the diff, and returns GO or NO-GO with `file:line` findings. |
| Scope and design drift silently during the build. | Approved docs are read-only. Changes go through `/feature-change`, which reopens the stage, marks later work stale and logs why. |
| One process for everything: too heavy for a bug fix, too light for a platform feature. | Tracks sized to the work: the full flow, a one-page `/small-change`, a `/fix-bug` that starts with a failing test, and recorded skips for design stages a feature doesn't need. |

## How it helps

### For an organization

- **Use AI coding without losing control.** Agents speed up delivery, but people still
  approve every stage, every gate is measured, and every override or skipped step is
  logged with a name and a reason. Leadership can allow AI-assisted development with
  clear guardrails instead of banning it or hoping for the best.
- **One way of delivering, across teams and repos.** Every feature follows the same
  stages, templates and definition of done. Teams can still adapt the templates
  (`architectures/_templates/`), so a common process doesn't mean one-size-fits-all.
- **Knowledge stays when people leave.** Why a feature was built, what was decided, what
  was rejected and what changed later is in the repo next to the code, not in someone's
  head or an expired chat.
- **Faster onboarding and handover.** A new developer reads `architectures/<feature>/` and
  the tracker instead of reverse-engineering the code. Work can move between people, or
  between a person and an agent, mid-feature.
- **Less rework, fewer surprises in review.** Requirements and design are agreed before code,
  the impact map lists what existing code could break, and the review checks the change
  against the agreed docs. Problems surface while they're cheap to fix.
- **Traceability and audit.** Each acceptance criterion maps to a named test, each task to a
  commit, each approval to a person. That trail helps with compliance questions, incident
  reviews and "why does it work this way?"
- **Visible progress.** `/feature-status` shows every feature's stage, tasks, blockers and
  stale docs across branches, without a separate tracking tool.

### For an individual developer

- **Start without a blank page.** Turn a rough idea into options, a BRD and a design through
  guided questions, with suggestions drawn from your own codebase.
- **Ship with confidence.** Test-first tasks, a regression check on every task and an
  independent review mean fewer "it worked on my machine" moments after merge.
- **Stop and resume freely.** Close the laptop mid-task; tomorrow, "continue" picks up the
  exact task and step, with your uncommitted work kept.
- **Hand the agent bigger work safely.** The process stops the agent at the points where it
  would otherwise guess: design changes, red baselines, skipped steps that turn out to be
  needed, failing tests it might be tempted to "fix" by weakening them.
- **Write less paperwork.** The docs are drafted for you from the interview and the code;
  you review and approve. Small changes and bug fixes get lighter tracks.
- **Learn a professional workflow.** Requirements, design, test-first development and code
  review, practised on your own projects with the reasoning written down.

**Not a fit** for throwaway scripts, one-off experiments, or repos with no tests and no
plan to add any. featuretale's gates need a test runner to measure anything. Questions
and trivial edits never trigger a flow, so it stays out of the way for small things.

## How it works

- **Nothing starts early.** Each stage waits until the one before it is approved by a person.
  Overrides are allowed, and every one is logged with a reason. Small features can skip the
  HLD or LLD as a recorded decision.
- **Asks before it writes.** Every stage interviews the right person with a fixed question
  set. What nobody answered goes under Assumptions, never into the doc as fact.
- **Tests first, every task.** Baseline, failing test, code, regression check, one commit.
  The failing run is logged as evidence, and the review checks it is there for every task.
- **Measured gates.** Changed-line coverage and "a named test for every acceptance criterion"
  are computed by scripts, not estimated. A gate that can't be measured says so.
- **Clean, reusable code.** Before writing, each task reuses existing constants, helpers and
  services; imports stay one-way, so no circular dependencies; any function above your
  complexity limit (e.g. 5) is split into small reusable functions. Both are checked by script.
  Names say what each thing is for (*first name*, not *name1*, in your language's casing), and comments explain why a
  block exists in 1–3 lines, with no change history; existing comments are edited, not
  appended to. An edit hook checks the comments every edit adds, even on plain prompts,
  and sends rule breaks straight back to Claude to fix.
- **Behaviour under load.** An optional load test shows how latency, throughput and errors
  change as load rises, where the system slows down and stops scaling, what runs out
  first, and whether it recovers. It runs only against safe targets, never production or
  a third party.
- **Independent review.** A separate reviewer subagent sees only the docs and the diff and
  returns GO or NO-GO with `file:line` findings.
- **GitHub and GitLab.** PR and `gh`, or MR and `glab`, detected from `origin`. featuretale
  never pushes and never opens the PR/MR itself.

## Install

```bash
claude plugin marketplace add pradeep-yenkuwale/featuretale
claude plugin install featuretale@featuretale --scope user
```

Or inside a session: `/plugin marketplace add pradeep-yenkuwale/featuretale`, then
`/plugin install featuretale@featuretale`, then `/reload-plugins`.

To make it standard for a team, see [project-scope setup](plugins/featuretale/README.md#install).

## Quick start

In your product repo:

```
/flow-setup                       # once: detects commands, base branch, host, coverage
/feature-idea                     # optional: shape a rough idea into options
/feature-brd password reset       # stage 1: creates feature/password-reset
/feature-ux                        # stage 2, features with UI: flows, states, low-fi mockups
/feature-hld  →  /feature-lld  →  /feature-plan  →  /feature-build  →  /feature-review
```

Starting a whole product, before any repo exists? Plan it first, on your machine:

```
/product-planning                 # interview the founder → product.md (problem, users, goals)
/product-design  →  /product-cto + /product-ux  →  /product-design   # features, MVP; CTO and UX reviews; seeds
/feature-brd ~/featuretale-products/<product>/features/F1-<slug>.md   # in the target repo
```

Lost track? `/feature-continue` picks up exactly where you stopped (even mid-task, in a new
session), and `/feature-status` shows every feature, its stage, tasks and what to run next.

## Skills

Full names are `/featuretale:<skill>`; the short form works when no other plugin uses the name.

| When | Skill | Writes |
| --- | --- | --- |
| Product, before repos | `/product-planning` | `product.md`: problem, personas, goals, scope, risks, assumptions (in the product home on your machine) |
| Product, before repos | `/product-design` | `product-design.md`: use cases, features, MVP and release slices; on approval one seed per feature |
| Product, before repos | `/product-cto` | `cto-review.md`: technical challenges, architecture direction, build vs buy, NFRs, spikes |
| Product, before repos | `/product-ux` | `ux-design.md`: principles, navigation, journeys, design-system foundation, low-fi mockups of key screens |
| Once per repo | `/flow-setup` | `architectures/_project.md`, `architectures/_service.md` |
| Optional | `/feature-idea` | `_ideas/<slug>/idea.md` |
| 1 | `/feature-brd` | `brd.md`, `tracker.md`, branch `feature/<slug>` |
| 2 (features with UI) | `/feature-ux` | `ux.md` and low-fi HTML mockups: every screen, every state, exact copy, `UX-n` criteria the build tests and the review checks |
| 3 | `/feature-hld` | `hld.md` |
| 4 | `/feature-lld` | `lld.md` with an impact map |
| 5 | `/feature-plan` | `plan.md`, tracker tasks |
| 6 | `/feature-build` | code and tests, one commit per task |
| Optional | `/feature-loadtest` | `loadtest.md`: how the system behaves under load (knee, saturation, recovery, bottleneck) |
| 7 | `/feature-review` | `review.md`, PR/MR description |
| After merge | `/feature-close` | release notes, tracker `done` |
| Any time | `/feature-continue` | picks up where the work stopped, including an interrupted task |
| Any time | `/feature-status`, `/feature-change` | status; controlled change to an approved doc |
| Smaller work | `/small-change` | one `mini-spec.md` (1–3 day changes, incl. API contract and concerns) |
| Bugs | `/fix-bug` | `bugfix.md` on `bugfix/<id>-<slug>`, failing `BUG-<id>` test first |

### Or just ask

You don't have to remember the commands. Ask in your own words and Claude routes the
request to the right skill, then asks before starting it:

| You say | Claude offers |
| --- | --- |
| "Add an endpoint so admins can deactivate users" | `/small-change` |
| "We need team workspaces with roles and billing" | `/feature-brd` |
| "Checkout returns a 500 when the cart is empty" | `/fix-bug` |
| "I want to build an app that helps clinics manage bookings" | `/product-planning` |
| "Design the screens for the booking feature" | `/feature-ux` |
| "What if users could schedule posts?" | `/feature-idea` |
| "How many users can the status endpoint handle?" | `/feature-loadtest` |
| "Where are we on payments?" | `/feature-status` (runs straight away; read-only) |
| "Continue", "where was I?" | `/feature-continue`: finds the work, shows where it stopped, resumes it |

Every offer includes **"just do it directly"**, and questions or trivial edits never
trigger a flow. Set `auto_invoke: confirm | suggest | off` in `architectures/_project.md`
to choose per repo. Gates and approvals apply either way.

## What it adds to your repo

```
your-app/
└── architectures/
    ├── _project.md                  # commands, base branch, host, coverage gates
    ├── _service.md                  # the service map: APIs, consumers, dependencies, data
    ├── _templates/                  # optional: your team's versions of the templates
    ├── _ideas/<slug>/idea.md
    ├── <feature-slug>/              # brd, ux (+ ux/ mockups), hld, lld, plan, loadtest, review + tracker.md
    ├── small-changes/<slug>/mini-spec.md
    └── bugfixes/<id>-<slug>/bugfix.md
```

Optional load-test scenarios go in `loadtests/<slug>/`.

Plain Markdown, reviewed in the same PR/MR as the code.

## Requirements

- Claude Code with plugin support.
- git, and a POSIX shell: macOS, Linux, or Git Bash on Windows. The scripts are sh + awk
  with no other dependencies.
- For the coverage gate, per-line coverage in **lcov, Cobertura XML or JaCoCo XML**, which
  covers practically every stack (jest, vitest, pytest-cov, JaCoCo, coverlet, go,
  cargo-llvm-cov, simplecov, PHPUnit, Xcode, Flutter).

### Any tech stack

featuretale doesn't assume a language. Every command (build, test, lint, coverage, load test,
complexity, dependency check) comes from your repo's profile, which `/flow-setup` detects
from the build files and CI: npm/pnpm/yarn, Maven/Gradle, dotnet, Go modules, Cargo, pip/
Poetry, Bundler, Composer, SwiftPM/Xcode, Flutter, and monorepos. The scripts are plain
`sh` + `awk` + `git`, and the conventions show how each test framework carries the
`AC-n:` test labels. Where a gate's tool isn't available for a stack, the gate says
NOT-EVALUATED rather than guessing.

## Documentation

- [Plugin reference](plugins/featuretale/README.md): every skill, the scripts, gating rules
- [Changelog](plugins/featuretale/CHANGELOG.md) and [roadmap](plugins/featuretale/ROADMAP.md)
- [Contributing](CONTRIBUTING.md): layout, tests, releasing

## License

[MIT](LICENSE) © [Pradeep Yenkuwale](https://github.com/pradeep-yenkuwale). Issues and pull
requests are welcome.
