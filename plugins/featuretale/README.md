# featuretale

Gated, test-first feature delivery for Claude Code. featuretale takes a feature from business
requirement to a reviewed feature branch: **BRD → HLD → LLD → plan → build → (load test) → review**.
Every stage writes into `architectures/<feature-slug>/` in your product repo, and
`tracker.md` records where the feature stands, so any developer or AI agent can resume at
the right step.

## Why use it

- **Organizations** get AI-assisted delivery with guardrails: people approve every stage,
  gates are measured by scripts, and every override or skip is logged. Features follow one
  process across teams, decisions stay in the repo when people leave, new developers
  onboard from the docs, and each acceptance criterion traces to a test, each task to a
  commit, each approval to a person.
- **Individual developers** start from guided questions instead of a blank page, ship
  test-first with an independent review, stop and resume mid-task, and hand the agent
  bigger work without it guessing at the risky points.

More in the repo README: [Why featuretale](../../README.md#why-featuretale) and
[How it helps](../../README.md#how-it-helps).

## Install

The plugin ships in the `featuretale` marketplace on GitHub.

```bash
# once per machine: add the marketplace
claude plugin marketplace add pradeep-yenkuwale/featuretale

# install: user scope = every project on this machine
claude plugin install featuretale@featuretale --scope user
```

Inside a session the same commands are `/plugin marketplace add pradeep-yenkuwale/featuretale` and
`/plugin install featuretale@featuretale`. Run `/reload-plugins` to pick up an install
without restarting.

| Scope | Where the skills load | Use it for |
| --- | --- | --- |
| `user` | every session, every project on your machine | personal use across repos |
| `project` | everyone in that repo, via committed `.claude/settings.json` | making the flow standard for a team |
| `local` | only you, only that repo | trying it out |

**Team (project scope).** Commit this to the product repo's `.claude/settings.json`
(`/flow-setup` can add it for you):

```json
{
  "extraKnownMarketplaces": {
    "featuretale": {
      "source": { "source": "github", "repo": "pradeep-yenkuwale/featuretale" }
    }
  },
  "enabledPlugins": {
    "featuretale@featuretale": true
  }
}
```

Each teammate still runs `claude plugin install featuretale@featuretale --scope project`
once per clone, after trusting the folder. Cloud sessions (claude.ai/code) don't load
locally installed plugins; configure the plugin in that environment separately.

## Skills

Full names are `/featuretale:<skill>`. The short form (`/feature-brd`) works unless another
command uses the same name.

**Plain requests work too.** Ask in your own words ("add an endpoint to deactivate users",
"login fails with a 500", "where are we on payments?") and Claude picks the matching skill,
then asks before starting it: the recommended skill, the nearest alternative, or "just do
it directly". Questions and trivial edits are handled without featuretale. Control it per
repo with `auto_invoke` in `_project.md`: `confirm` (default), `suggest` (only name the
command) or `off` (only typed commands). `/feature-close` always needs typing. Routing
rules: conventions §12.

| Step | Skill | Writes |
| --- | --- | --- |
| Product: plan | `/product-planning [idea]` | `<product home>/<product>/product.md` (outside any repo) |
| Product: design | `/product-design [product]` | `product-design.md` (use cases, features, slices); on approval `features/F<n>-<slug>.md` seeds |
| Product: CTO review | `/product-cto [product]` | `cto-review.md` (challenges, architecture direction, build vs buy, NFRs, spikes) |
| Product: UX review | `/product-ux [product]` | `ux-design.md` (principles, navigation, journeys, design-system foundation) and low-fi mockups of key screens |
| 0 Repo setup | `/flow-setup` | `architectures/_project.md`, `architectures/_service.md` |
| Optional, before stage 1 | `/feature-idea [idea]` | `architectures/_ideas/<slug>/idea.md` |
| 1 Business requirements | `/feature-brd [name]` | `brd.md`, `tracker.md`, branch `feature/<slug>` (moves `idea.md` in) |
| 2 UX (required when the feature has UI) | `/feature-ux [slug]` | `ux.md` (flows, screens, every state, copy, accessibility, `UX-n` criteria) and low-fi HTML mockups in `ux/` |
| 3 High-level design | `/feature-hld [slug]` | `hld.md` |
| 4 Low-level design | `/feature-lld [slug]` | `lld.md` with impact map |
| 5 Task plan | `/feature-plan [slug]` | `plan.md`, tracker tasks |
| 6 Build | `/feature-build [slug] [task]` | code, tests, one commit per task |
| 7 Review and sign-off | `/feature-review [slug]` | `review.md`, PR/MR description |
| After merge | `/feature-close [slug]` | release notes, tracker `done` |
| 6b Optional: load test | `/feature-loadtest [slug] [shape]` | `loadtest.md`, scenario in `loadtests/<slug>/` |
| Any time | `/feature-continue [slug]` | resume where the work stopped (stage, interrupted task, review fixes) |
| Any time | `/feature-status [slug]` | read-only status |
| Any time | `/feature-change <slug>` | controlled change to approved docs |
| Small enhancement | `/small-change` | `small-changes/<slug>/mini-spec.md` |
| Bug | `/fix-bug [id]` | `bugfixes/<id>-<slug>/bugfix.md`, branch `bugfix/<id>-<slug>` |

Typing `/feature-` lists the whole flow in order.

## How it works

- **Stage gating.** A stage refuses to start until the stage before it is `approved` in
  `tracker.md`. Type `override` (with a reason) to continue anyway; every override is logged.
  A feature that doesn't need its own HLD or LLD can skip it as a recorded decision (name and
  reason); the next doc covers the essentials.
- **Design that scales.** The HLD maps every connection between services (internal or
  external, sync or async, timeout, failure handling) and who owns which data; the LLD
  adds domain models, module interfaces, a schema designed from its access patterns, and
  an internal call graph. The review checks the code against them.
- **Service context.** `_service.md` maps the service (responsibilities, exposed APIs and
  events with their consumers, dependencies, owned data) with `file:line` evidence. Skills
  start from it and check the code before relying on it; each feature, small change or bug
  fix updates it in its own PR/MR, and the review flags anything missing.
- **Ask before writing.** Each stage interviews the right person (product owner, tech lead,
  developer) with a fixed question set (`questions.md`, ★ = required), then drafts. Anything
  not answered goes to Assumptions / Open questions, never into the doc as fact.
- **People approve.** "Approve this <stage> as final? (yes / changes)". The agent never
  approves its own work. Self-approvals by a solo developer are marked as such.
- **AI suggestions.** Each doc ends with 3–7 improvement ideas you mark accept / reject / later.
- **Test-first build.** Each task: baseline tests → failing test (logged as red evidence) →
  code → regression check → one commit. Stops on a red baseline, two failed attempts, or a needed design change.
- **Clean code, measured.** Each task reuses existing constants, helpers and services before
  writing new ones, keeps imports one-way (no circular dependencies), and splits any
  function above `complexity_max` into small reusable functions; `code-check.sh` measures both.
  Names say what each function, variable and key is responsible for, and comments (1–3
  lines, only where needed) explain purpose and need, never change history; existing
  comments are updated in place.
- **Behaviour under load (optional).** `/feature-loadtest` runs a smoke run, then a step,
  spike or soak load against a safe target, and reports how the system behaves: latency
  and throughput as load rises, where it slows down (knee) and stops scaling, what runs
  out first, and whether it recovers. HLD targets are checked second. Production and
  third-party APIs are never loaded.
- **Independent review.** `/feature-review` runs the `feature-reviewer` subagent on the docs and
  the diff only, and returns GO / NO-GO. NO-GO adds fix tasks and sends the feature back to build.
- **GitHub and GitLab.** The host is detected from `origin`: GitHub uses PR and `gh`, GitLab
  uses MR and `glab`. featuretale never pushes and never opens the PR/MR itself; it prints the command.

## Product repo layout

```
your-app/
├── .claude/settings.json          # optional: enables featuretale for the team
├── CLAUDE.md                      # optional: short note pointing to architectures/
└── architectures/
    ├── _project.md                # /flow-setup: commands, base branch, host, coverage gates
    ├── _service.md                # /flow-setup: what the service does, APIs, dependencies, data
    ├── _templates/                # optional team overrides: brd.md, hld.md, lld.md, plan.md, ...
    ├── _ideas/<slug>/idea.md      # /feature-idea: shaped ideas, kept even if dropped
    ├── <feature-slug>/            # lives on feature/<slug> until the PR/MR merges
    │   ├── idea.md (if any)  brd.md  hld.md  lld.md  plan.md  loadtest.md  review.md
    │   └── tracker.md             # stage + task status, decisions log (written by tracker.sh)
    ├── small-changes/<slug>/mini-spec.md
    └── bugfixes/<id>-<slug>/bugfix.md
loadtests/<slug>/                  # /feature-loadtest scenario (results/ not committed)
```

## Scripts

All in `scripts/`, POSIX sh + awk, no other dependencies (macOS, Linux, Git Bash on Windows).

| Script | Purpose |
| --- | --- |
| `tracker.sh` | the only writer of tracker status: `init`, `get`, `set` (incl. `skipped` for HLD/LLD), `task`, `tasks`, `log`, `stale`, `close`, `validate`, `red-check` (test-first evidence), `path` |
| `find-features.sh` | features across the working tree, local and remote `feature/*` branches (`--planned`, `--slug`, `--fetch`) |
| `git-host.sh` | `host`, `cli`, `term` (PR/MR), `base`, `check`, `info`, `pr-command` |
| `check-branch.sh` | parse `feature/<slug>` / `bugfix/<id>-<slug>`, `--list`, `--slug`, `--clean`, `--exists`, `--git-state` (merge/rebase in progress), `--merged` (work already merged, any merge style) |
| `changed-coverage.sh` | changed-line coverage from `git diff` + lcov, Cobertura XML or JaCoCo XML → PASS / FAIL / NOT-EVALUATED |
| `ac-coverage.sh` | a named test exists for every `AC-n` in a spec (`--bug <id>` for bug fixes) |
| `load-check.sh` | `host` (target allowed?), `run` (runs `cmd_loadtest` safely, samples `cmd_load_monitor`), `analyze` (k6 / JMeter / vegeta / generic CSV → load curve, knee, saturation, recovery, drift, targets) |
| `code-check.sh` | `complexity` (no function over `complexity_max`), `deps` (no new circular dependencies) and `comments` (added comments that break the comment rules) on changed files, or `comments --file <path>` on one file |
| `comment-hook.sh` | edit hook (`hooks/hooks.json`): after each Edit or Write, checks the comments that edit added and sends rule breaks back to Claude to fix. Off with `comment_hook: off` or `FEATURETALE_COMMENT_HOOK=off` |
| `product.sh` | product level, outside repos: `home`, `init`, `list`, `status`, `path`, `set` (gated statuses for product, design, cto), `check` (personas and goals → use cases → features, slices, dependencies, evidence), `seed`, `log` |
| `ux-check.sh` | a UX spec and its mockups agree: every screen has its mockup, every listed state is in it (`data-state`), nothing loads from the network, every `UX-n` names real screens |
| `profile-check.sh` | profile drift: version, missing keys, placeholders, stale commands |

Every gate reports **PASS**, **FAIL** or **NOT-EVALUATED** with a reason. A check that has
nothing to measure never passes by default, and a GO with unevaluated gates says so.

Run any script with `--help` for usage.

## Develop and test

```bash
claude --plugin-dir ./plugins/featuretale        # load the working copy for one session
claude plugin validate .                      # validate marketplace + plugin manifests
sh tests/run-tests.sh                         # script test suite (tracker, branches, host)
```

See [`../../tests/README.md`](../../tests/README.md) for the end-to-end evaluation on the
fixture repo, and [CHANGELOG.md](CHANGELOG.md) for versions.
