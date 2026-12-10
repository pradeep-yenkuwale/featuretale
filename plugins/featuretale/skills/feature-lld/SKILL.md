---
name: feature-lld
description: "Stage 3 of the featuretale flow: read the approved BRD and HLD plus the real code, and write lld.md with API specs, schemas, an error matrix, an impact map and a test plan. Use when a feature's HLD is approved and the user asks for its detailed or low-level design, API or schema design, or says 'continue' or 'next step' on a feature whose next stage is lld."
argument-hint: "[feature-slug]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - Bash(git status *)
  - Bash(git branch *)
  - Bash(git switch *)
  - Bash(git rev-parse *)
  - Bash(git log *)
  - Bash(git grep *)
  - Bash(git add *)
  - Bash(git commit *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-lld: Low-Level Design (stage 3)

**Run by:** the developer(s) who will build it, with tech-lead review.
**Writes:** `architectures/<slug>/lld.md`, including the **Impact map**.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context and gate

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop).
3. Resolve the slug (`$ARGUMENTS`, else `find-features.sh` and ask). Be on `feature/<slug>`.
4. Gate: `hld` must be `approved` or `skipped` (else stop and offer: write the HLD, skip it
   as a recorded decision (conventions §4.9), or override with a reason). If `hld` is
   `skipped`, start `lld.md` with an **Architecture notes** section covering what the HLD
   would have decided (components touched, data flow, integrations, security,
   observability), and read the code instead of `hld.md`. While reading the code and
   designing, re-check the HLD signs (conventions §4.9 "Keep checking"); highlight any the
   skip didn't account for before designing around them. To skip the LLD itself, run the
   skip check for `lld` first. If `lld` is
   already `approved` → `/feature-change`. If `draft`/`in_review` → offer to resume. If it is `stale`, read the tracker log for the upstream change, update this doc for it only (add a Change history entry), set it `in_review`, and go straight to approval (re-confirmation).
5. Read `brd.md` and `hld.md`. Then read the **actual code** in every module the HLD names:
   controllers/handlers, services, models/schemas, existing endpoints, tests. The design
   must follow the patterns already there (naming, error format, DTOs, DI, folder layout).
   Also read `shared_paths` from `_project.md`: the LLD's **Reuse and dependencies**
   section (conventions §13) names the constants, helpers and services to reuse with their
   paths, new shared pieces and where they go, the import direction for the touched
   modules, and any design pattern with a one-line reason.
6. `tracker.sh set <slug> lld draft --owner "<developer>"`.

## 2. Interview

Use `${CLAUDE_SKILL_DIR}/questions.md`. Propose concrete answers from the code (e.g. "Existing
endpoints return `{ code, message }` errors; use the same?").

## 3. Impact map (don't break what exists)

Build the impact map before writing the rest. For every existing module, API, DB
table/collection, event/topic, shared component and config the feature touches:

1. Find its callers and consumers with Grep / `git grep` (and LSP references if available).
2. Find the existing tests that cover it.
3. Rate the risk **high / medium / low** (high = many callers, public API, data migration,
   no tests).
4. A **high-risk item without tests** gets a required *characterisation test* entry: it
   becomes a plan task that runs **before** the change.

## 4. Produce

1. Template: `architectures/_templates/lld.md` if present, else `${CLAUDE_SKILL_DIR}/template.md`.
2. Write `architectures/<slug>/lld.md`: file-level change list, API specs, schemas and
   migrations (with rollback), state machine, sequence diagrams for the main flows (Mermaid),
   error matrix, config/flags, impact map, test plan, and the **BRD AC → test case** table
   (every `AC-n` gets at least one named test `AC-n: ...`, integration or e2e).
3. Number sections (`§3.2`) so plan tasks can link to them.
4. `tracker.sh set <slug> lld in_review`.

## 5. AI suggestions

3–7 suggestions (conventions §6). For an LLD, look for: API consistency with existing
endpoints, idempotency, race conditions, migration safety and reversibility, missing
indexes, N+1 queries, test gaps. Record accept / reject / later; fold accepted ones in.

## 6. Approve and hand off

1. Summarise: files to change/add, APIs, schema changes, high-risk impact items, AC→test
   coverage, open questions.
2. Ask: **"Approve this LLD as final? (yes / changes)"** and who approves (tech lead review).
3. On yes: `tracker.sh set <slug> lld approved --by "<name>"` (`--self` if author),
   `tracker.sh validate <slug>`, commit as `docs(<slug>): lld approved`.
4. Next: **`/feature-plan <slug>`**.
