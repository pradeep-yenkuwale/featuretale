---
name: feature-lld
description: "Stage 4 of the featuretale flow: read the approved BRD and HLD plus the real code, and write lld.md with API specs, schemas, an error matrix, an impact map and a test plan. Use when a feature's HLD is approved and the user asks for its detailed or low-level design, API or schema design, or says 'continue' or 'next step' on a feature whose next stage is lld."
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

# /feature-lld: Low-Level Design (stage 4)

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
5. Read `brd.md`, `ux.md` (if `ux` is approved) and `hld.md`. Then read the **actual code** in every module the HLD names:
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

1. Find its callers and consumers: the *Consumers* column of `architectures/_service.md`
   (conventions §15) for exposed APIs and events, including ones in other repos the code
   can't show, then Grep / `git grep` (and LSP references if available) inside this repo.
2. Find the existing tests that cover it.
3. Rate the risk **high / medium / low** (high = many callers, public API, data migration,
   no tests).
4. A **high-risk item without tests** gets a required *characterisation test* entry: it
   becomes a plan task that runs **before** the change.

## 4. Produce

1. Template: `architectures/_templates/lld.md` if present, else `${CLAUDE_SKILL_DIR}/template.md`.
2. Write `architectures/<slug>/lld.md`: file-level change list, reuse and dependencies,
   **domain models and interfaces**, API specs, **data model designed for scale**
   (migrations with rollback), state machine, sequence diagrams and the **internal call
   graph** for the main flows (Mermaid), error matrix, config/flags, impact map, test plan,
   and the **BRD AC → test case** table (every `AC-n` gets at least one named test
   `AC-n: ...` at the `ac_test_level` from `_project.md`, labelled the way conventions §10
   shows for this stack). With `ux.md`: a **screens → components** table (each SC-n: the
   UI components and state it uses, existing ones reused with their paths, the API calls
   behind each state) and a **UX criterion → test** table (every `UX-n` gets a named test
   `UX-n: ...` at the level `ux.md` says, or is marked manual with who checks it).
   - **Domain models and interfaces** (§2b): the business objects the feature adds or
     changes (fields, the rules that must always hold, which module owns each), the data
     shapes that cross a boundary (request/response, events, DTOs), and the interfaces
     between modules (methods with inputs, outputs and errors; who implements, who calls).
     Interfaces follow the one-way dependency rule (conventions §13): a shared interface
     lives in the shared module, and a feature module depends on the interface, not on
     another feature's implementation. Field, key, method and column names follow the
     naming rules (conventions §13 "Names"): each says its responsibility and matches the
     names the code already uses for the same concept, so the build copies them as is.
   - **Data model designed for scale** (§4): start from how the data is used, not from the
     fields. List the main queries and writes with their expected frequency, then give
     every query an index (or say why it doesn't need one). State volume and growth (from
     the HLD), retention and archiving, and what changes at 10× (partitioning, sharding
     key, read replica, cache, TTL). Make every schema change backward compatible: add
     new columns or fields as optional, migrate the data, switch the code, and remove the
     old ones in a later release; never rename or drop in the same release as the code
     that stops using them. Include the audit fields and tenancy the repo's other tables
     use, and prefer an extensible shape (a lookup table or enum the code owns) over values
     hard-wired in many places.
   - **Internal call graph** (§6a): for each main flow, which module, class or function
     calls which, down to the data store and outbound connections, matching the HLD's
     interaction map. Calls between modules go only in the allowed direction (§2a).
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
