---
name: feature-hld
description: "Stage 3 of the featuretale flow: read the approved BRD and the current architecture, interview the tech lead, and write hld.md (components, data flow, integrations, security, observability, ADRs). Use when a feature's BRD and UX spec (or its not-needed decision) are approved and the user asks for its high-level design or architecture, or says 'continue' or 'next step' on a feature whose next stage is hld."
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
  - Bash(git add *)
  - Bash(git commit *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-hld: High-Level Design (stage 3)

**Run by:** tech lead or architect. **Writes:** `architectures/<slug>/hld.md`.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context and gate

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → ask for `/flow-setup`, stop).
3. Resolve the slug from `$ARGUMENTS`; with none, run `find-features.sh` and ask.
4. Make sure you are on `feature/<slug>` (conventions §4.6).
5. Gate: `tracker.sh get <slug>`. `brd` must be `approved` and `ux` must be `approved` or
   `not_needed` (tracker.sh enforces it), otherwise stop and say what is missing:
   `/feature-ux <slug>` for a feature with UI (or take an `override` with a reason). If the user says the feature doesn't
   need an HLD, don't write one: run the skip check first (conventions §4.9: list any
   signs in the BRD and code that an HLD is needed, and ask), then record the skip and
   point to `/feature-lld <slug>`. If `hld` is already `approved`, point to
   `/feature-change <slug>` and stop. If it is `draft`/`in_review`, offer to resume. If it is `stale`, read the tracker log for the upstream change, update this doc for it only (add a Change history entry), set it `in_review`, and go straight to approval (re-confirmation).
6. Read `brd.md` in full, and `ux.md` with its screens if `ux` is approved: the HLD's
   components, data flow and APIs must serve every screen and state it lists (loading,
   offline, partial data shape the APIs and caching).
   Read `brd.md` in full. Scan the current architecture: README, service/module folders
   from `_project.md`, other `architectures/*/hld.md`, infra files (docker-compose, k8s,
   terraform, CI), and existing integrations relevant to the BRD.
7. **Map the connections** the feature will touch, before the interview. Start from
   `architectures/_service.md` (conventions §15): its *Depends on*, *Exposes* and *Owns
   data* rows are the current connections; open the evidence of each row the feature
   touches to confirm it, then search the code for what the file doesn't list:
   - outbound calls: HTTP/gRPC clients and their base URLs in config, SDKs of external
     providers (payments, email, push, storage, auth);
   - messaging: queue/topic producers and consumers, event names, webhooks in and out;
   - shared state: databases, caches and buckets used by more than one service;
   - inbound: who calls the touched services today (routes, consumers, cron jobs).
   Classify each connection: **internal** (our services) or **external** (third party),
   **sync** (caller waits) or **async** (queue, event, job), protocol, and owner. This
   becomes the *Service interaction map* (§3a of the template).
8. `tracker.sh set <slug> hld draft --owner "<tech lead>"`.

## 2. Interview

Use `${CLAUDE_SKILL_DIR}/questions.md`. Before round 1, show what you learned from the
repo ("Existing services that look relevant: ..."), so the questions confirm rather
than ask from zero.

## 3. Produce

1. Template: `architectures/_templates/hld.md` if present, else `${CLAUDE_SKILL_DIR}/template.md`.
2. Write `architectures/<slug>/hld.md` with:
   - Context and component diagrams in Mermaid (` ```mermaid ` blocks). New components
     are clearly marked as new.
   - **Service interaction map** (§3a): one row per connection the feature adds, changes or
     relies on, with direction, internal/external, sync/async, protocol, purpose, expected
     volume, timeout and retry, and what happens when it fails. Then a summary line
     (services involved, external dependencies, new connections, longest synchronous
     chain) and a Mermaid graph built from the table. Flag, and raise with the tech lead,
     these shapes: a synchronous chain deeper than 3 hops on a user request; a new
     external dependency on the request path; one request fanning out to many services;
     two services sharing a database or table; services calling each other in a cycle; a
     call with no timeout or no defined failure behaviour.
   - Data flow for each main BRD story.
   - Technology choices as short ADRs: decision, alternatives considered, why.
   - NFR table with numbers from the interview. No number given → Assumptions. Check the
     interaction map against them: a p95 target has to fit the sum of the synchronous
     hops, and a throughput target has to fit every dependency's limits (rate limits,
     quotas, connection pools).
   - **Data design at the system level** (§6): which service owns which data, and for
     each store the main access patterns, expected volume and growth, retention, and how
     it scales (indexes, partitioning, read replicas, caching). The table-level detail is
     the LLD's job.
   - A traceability table: every BRD `US-n`/`AC-n` maps to at least one HLD component.
     Any story without a component is a gap: raise it as an Open question.
3. `tracker.sh set <slug> hld in_review`.

## 4. AI suggestions

3–7 suggestions (conventions §6). For an HLD, look for: simpler designs, existing
services or libraries to reuse, fewer or async connections where the map shows a long
synchronous chain, failure modes, scaling limits, cost, and a short STRIDE
pass (spoofing, tampering, repudiation, information disclosure, denial of service,
elevation of privilege). Record accept / reject / later; fold accepted ones in.

## 5. Approve and hand off

1. Summarise: components touched/new, key decisions, NFR targets, top risks, open questions.
2. Ask: **"Approve this HLD as final? (yes / changes)"** and who is approving (tech lead).
3. On yes: `tracker.sh set <slug> hld approved --by "<name>"` (`--self` if author),
   `tracker.sh validate <slug>`, commit `hld.md` + `tracker.md` as `docs(<slug>): hld approved`.
4. Next: **`/feature-lld <slug>`**, run by the developer(s) who will build it.
