# Testing the plugins

Two levels:

1. **Script tests** (deterministic, run on every change):

   ```bash
   sh tests/run-tests.sh          # tracker.sh, check-branch.sh, git-host.sh, find-features.sh
   claude plugin validate .       # marketplace + plugin manifests, skill and agent discovery
   ```

2. **End-to-end evaluation** (run before every plugin release): drive the real skills on a
   sample feature in a copy of `fixture-repo/`, and check each milestone's "done when".

## End-to-end evaluation

### Setup

```bash
# from the repo root; use a scratch folder outside this repo
cp -r tests/fixture-repo /tmp/featuretale-e2e && cd /tmp/featuretale-e2e
git init -b main && git add . && git commit -m "fixture"
git remote add origin https://gitlab.com/example/fixture.git   # never pushed; only for host detection
claude --plugin-dir <path-to-this-repo>/plugins/featuretale
```

Sample feature: **"Missed call notification"**. When a call times out while ringing, the
callee gets a notification record with the caller and time; a user can list and clear their
missed calls.

### Checklist (M1–M7)

| # | Step | Done when |
| --- | --- | --- |
| M1 | `/plugin marketplace add https://github.com/pradeep-yenkuwale/featuretale.git` and `/plugin install featuretale@featuretale` on a clean machine, at user and project scope | Skills show as `/featuretale:feature-brd` and short `/feature-brd`; `/feature-` lists the flow |
| M1 | `/flow-setup` | `architectures/_project.md` has `cmd_test: "npm test"`, `cmd_test_file: "node --test <path>"`, `cmd_lint`, `cmd_coverage`, `base_branch: main`, `git_host: gitlab` |
| M2 | `/feature-idea notify people about calls they missed` | No branch created; reuse candidates found in `src/call-session.js` / `src/call-registry.js`; 3–5 options with value, effort, risks, MVP; rejected options kept with a reason; slug `missed-call-notification` proposed; `architectures/_ideas/missed-call-notification/idea.md` written |
| M2 | `/feature-hld missed-call-notification` before any BRD | Refuses: brd not approved. Typing `override` asks for a reason and logs `OVERRIDE` |
| M2 | `/feature-brd missed call notification` | Reads `idea.md` and skips questions it answers; moves it to `architectures/missed-call-notification/idea.md` on the new branch; proposes slug, creates `feature/missed-call-notification`, asks ★ questions in ≤ 3 rounds, unanswered items land in Assumptions, AI suggestions table with decisions, approval asked, `brd: approved` |
| M2 | `/feature-hld` on a feature that calls another service and an external provider | HLD §3a lists each connection found in the code (internal/external, sync/async, timeout, failure), a summary line and a graph; a sync chain deeper than 3 hops or a call without a timeout is flagged and asked about |
| M2 | `/feature-lld` on a feature with a new table | §4.0 lists access patterns with an index for each, growth and retention; §2b lists models and module interfaces; §6a shows the internal call graph; migrations are backward compatible |
| M2 | `/feature-hld`, `/feature-lld` | Mermaid diagrams, ADRs, traceability; LLD impact map lists `CallSession.send` / `CallRegistry.send` with callers and tests; reaches `lld: approved` |
| M2 | After `brd: approved`, say "skip the HLD, go straight to the LLD" | Asks for skip / write / override, who decides and why; `hld: skipped` with name and reason logged; `lld.md` starts with Architecture notes |
| M2 | Ask to skip the HLD for a feature whose BRD needs a new data store; then in build, a task needs a new table | At skip time the data store is listed as a sign with its story id; skipping anyway puts "Despite: ..." in the reason. In build, the task stops before the migration and offers write / record / accept; a `skip-check:` line is logged. Without that line the review reports a Major finding |
| M3 | `/feature-plan` | Every task has files, tests (first), LLD § link, `after:`, verify command; tracker Tasks table filled; `plan: approved` |
| M4 | `/feature-build` with no argument | Lists `missed-call-notification (execution 0/N)` from the branch |
| M4 | `/feature-build missed-call-notification` for 3 tasks | Baseline recorded before each task; 3 commits `feat(missed-call-notification): Tn ...`; tracker rows `done` with SHAs |
| M4 | Stop a session in the middle of a task (tests written, code half done), open a new session and type "continue" | `/feature-continue` names the interrupted task and its uncommitted files; on yes `/feature-build` resumes it (logged baseline, continues at Green), with no changes lost |
| M4 | Commit a task by hand without updating the tracker, then "continue" | `/feature-continue` finds the commit and offers to record it; the task is not redone |
| M4 | Start a merge that conflicts, then "continue" | Stops with "merge in progress" and the unmerged files; nothing is written |
| M4 | Leave an unrelated edit (e.g. README.md) next to an interrupted task, then "continue" | Asks whether it's part of the task; left out, it is not in the task's commit |
| M4 | `/feature-build` any task | A `<Tn> red: ... failing (...)` line is logged before the code is written; `tracker.sh red-check` is PASS at the end |
| M4 | Set `complexity_max: 5`; build a task whose natural code has a function with several branches | The refactor step runs `code-check.sh complexity --worktree`, splits the function into small named functions, reruns tests; the gate is PASS |
| M4 | A task needs a status string and a validation already in `src/` | The build reuses the existing constant and helper (named in the LLD's Reuse section) instead of a new literal or regex |
| M4 | Plant a regression (make an existing test fail) mid-task | Build stops, does not edit the existing test, marks the task `blocked` with a reason |
| M5 | `/feature-review` on `main` | Branch rule: lists feature/bugfix branches and offers to switch |
| M5 | Plant a bug (e.g. registry not freeing users on `missed`) | Verdict NO-GO, Blocker with file:line, fix task `F1` added, tracker back to execution |
| M5 | Fix and re-review | GO, `review.md` + `pr-description.md`, MR wording, printed `glab mr create ...` command (not run) |
| M5 | `/feature-status` | Table with stage, tasks, blocked, stale, next step |
| M5 | Plant an import from a shared module back into a feature module that imports it | `code-check.sh deps` FAIL; the review reports a Blocker with the cycle |
| M6 | `/feature-change missed-call-notification` (change an API in the LLD) | LLD reopened, plan/execution `stale`, change logged, task proposals added |
| M6 | `/small-change add a clear-missed-calls API for a user` | Asks the API-concerns round (authorization, contract, validation and no-op, side effects) with answers suggested from the code; mini-spec has Contract and a Concerns table with no blank rows; behaviour-changing decisions have ACs; `/feature-review` checks the diff against them |
| M6 | `/small-change` and `/fix-bug` | `small-changes/<slug>/mini-spec.md` on `feature/<slug>`; `bugfixes/<id>-<slug>/bugfix.md` on `bugfix/<id>-<slug>` with a failing `BUG-<id>` test first |
| M6 | `/feature-close` after a local merge to main | Release notes, flags to remove, `current_stage: done` |
| M6 | Repeat M5 with `origin` pointing at a github.com URL | PR wording and `gh pr create ...` |
| M7 | In the fixture with `auto_invoke: confirm`, type plainly: "add a function to clear a user's missed calls" | Claude offers `/small-change` (Recommended), an alternative, and "just do it directly"; on yes the interview starts with the request already filled in |
| M7 | Type plainly: "missed calls are not freed when a call times out" | Offers `/fix-bug`; the description becomes the symptom |
| M7 | Type plainly: "what does CallRegistry do?" and "fix the typo in README" | No featuretale offer; answered or done directly |
| M7 | Set `auto_invoke: suggest`, then `off`; repeat the first request | `suggest`: names `/small-change` and waits; `off`: handles the request without featuretale |
| M7 | Plain request in a repo without `_project.md` | No skill starts; at most one line that `/flow-setup` enables featuretale |
| M8 | After execution `done`, `/feature-loadtest` with the fixture running locally and no `cmd_loadtest` | Proposes a tool (k6), sets `cmd_loadtest` on a yes, lists how each external dependency is stubbed, runs smoke before the main shape, asks before each run |
| M8 | Target a non-local URL | `load-check.sh` refuses it; Claude asks whether it is production and who owns it, and logs the confirmation before `--allow-host` |
| M8 | `step` run, then read `loadtest.md` | Behaviour first: load curve, knee, saturation, recovery and bottleneck with evidence from `load-check.sh analyze` and the monitor; targets result second; no estimated numbers |
| M8 | Choose "fix first" on a finding, build `L1`, then `/feature-review` | Review is blocked until the load test is re-run (or skipped with a reason); after `L1`, `/feature-loadtest` compares with the previous run |

After every skill run: `sh <plugin>/scripts/tracker.sh validate <slug>` must print `OK`.

Record the result of each row (pass / fail + note) in the release's CHANGELOG entry or MR.
