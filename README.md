# featuretale

**Gated, test-first feature delivery for Claude Code.**

featuretale turns Claude Code into a disciplined delivery partner. It takes a feature from a
rough idea to a reviewed branch, one approved stage at a time, and writes the feature's
whole story into your repo: the requirements, the design, the plan, the decisions, and a
tracker that any developer or agent can pick up from.

```
idea → BRD → HLD → LLD → plan → test-first build → independent review → close
```

- **Nothing starts early.** Each stage waits until the one before it is approved by a person.
  Overrides are allowed, and every one is logged with a reason.
- **Asks before it writes.** Every stage interviews the right person with a fixed question
  set. What nobody answered goes under Assumptions, never into the doc as fact.
- **Tests first, every task.** Baseline, failing test, code, regression check, one commit.
- **Measured gates.** Changed-line coverage and "a named test for every acceptance criterion"
  are computed by scripts, not estimated. A gate that can't be measured says so.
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
/feature-hld  →  /feature-lld  →  /feature-plan  →  /feature-build  →  /feature-review
```

Lost track? `/feature-continue` picks up exactly where you stopped (even mid-task, in a new
session), and `/feature-status` shows every feature, its stage, tasks and what to run next.

## Skills

Full names are `/featuretale:<skill>`; the short form works when no other plugin uses the name.

| When | Skill | Writes |
| --- | --- | --- |
| Once per repo | `/flow-setup` | `architectures/_project.md` |
| Optional | `/feature-idea` | `_ideas/<slug>/idea.md` |
| 1 | `/feature-brd` | `brd.md`, `tracker.md`, branch `feature/<slug>` |
| 2 | `/feature-hld` | `hld.md` |
| 3 | `/feature-lld` | `lld.md` with an impact map |
| 4 | `/feature-plan` | `plan.md`, tracker tasks |
| 5 | `/feature-build` | code and tests, one commit per task |
| 6 | `/feature-review` | `review.md`, PR/MR description |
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
| "What if users could schedule posts?" | `/feature-idea` |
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
    ├── _templates/                  # optional: your team's versions of the templates
    ├── _ideas/<slug>/idea.md
    ├── <feature-slug>/              # brd, hld, lld, plan, review + tracker.md
    ├── small-changes/<slug>/mini-spec.md
    └── bugfixes/<id>-<slug>/bugfix.md
```

Plain Markdown, reviewed in the same PR/MR as the code.

## Requirements

- Claude Code with plugin support.
- git, and a POSIX shell: macOS, Linux, or Git Bash on Windows. The scripts are sh + awk
  with no other dependencies.
- For the coverage gate, a test runner that can write lcov (jest, vitest, c8, pytest-cov,
  go, flutter, and most others).

## Documentation

- [Plugin reference](plugins/featuretale/README.md): every skill, the scripts, gating rules
- [Changelog](plugins/featuretale/CHANGELOG.md) and [roadmap](plugins/featuretale/ROADMAP.md)
- [Contributing](CONTRIBUTING.md): layout, tests, releasing

## License

[MIT](LICENSE) © [Pradeep Yenkuwale](https://github.com/pradeep-yenkuwale). Issues and pull
requests are welcome.
