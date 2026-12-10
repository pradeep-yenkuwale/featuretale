---
name: feature-hld
description: "Stage 2 of the featuretale flow: read the approved BRD and the current architecture, interview the tech lead, and write hld.md (components, data flow, integrations, security, observability, ADRs). Use when a feature's BRD is approved and the user asks for its high-level design or architecture, or says 'continue' or 'next step' on a feature whose next stage is hld."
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

# /feature-hld: High-Level Design (stage 2)

**Run by:** tech lead or architect. **Writes:** `architectures/<slug>/hld.md`.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context and gate

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → ask for `/flow-setup`, stop).
3. Resolve the slug from `$ARGUMENTS`; with none, run `find-features.sh` and ask.
4. Make sure you are on `feature/<slug>` (conventions §4.6).
5. Gate: `tracker.sh get <slug>`. `brd` must be `approved`, otherwise stop and say what is
   missing (or take an `override` with a reason). If the user says the feature doesn't
   need an HLD, don't write one: run the skip check first (conventions §4.9: list any
   signs in the BRD and code that an HLD is needed, and ask), then record the skip and
   point to `/feature-lld <slug>`. If `hld` is already `approved`, point to
   `/feature-change <slug>` and stop. If it is `draft`/`in_review`, offer to resume. If it is `stale`, read the tracker log for the upstream change, update this doc for it only (add a Change history entry), set it `in_review`, and go straight to approval (re-confirmation).
6. Read `brd.md` in full. Scan the current architecture: README, service/module folders
   from `_project.md`, other `architectures/*/hld.md`, infra files (docker-compose, k8s,
   terraform, CI), and existing integrations relevant to the BRD.
7. `tracker.sh set <slug> hld draft --owner "<tech lead>"`.

## 2. Interview

Use `${CLAUDE_SKILL_DIR}/questions.md`. Before round 1, show what you learned from the
repo ("Existing services that look relevant: ..."), so the questions confirm rather
than ask from zero.

## 3. Produce

1. Template: `architectures/_templates/hld.md` if present, else `${CLAUDE_SKILL_DIR}/template.md`.
2. Write `architectures/<slug>/hld.md` with:
   - Context and component diagrams in Mermaid (` ```mermaid ` blocks). New components
     are clearly marked as new.
   - Data flow for each main BRD story.
   - Technology choices as short ADRs: decision, alternatives considered, why.
   - NFR table with numbers from the interview. No number given → Assumptions.
   - A traceability table: every BRD `US-n`/`AC-n` maps to at least one HLD component.
     Any story without a component is a gap: raise it as an Open question.
3. `tracker.sh set <slug> hld in_review`.

## 4. AI suggestions

3–7 suggestions (conventions §6). For an HLD, look for: simpler designs, existing
services or libraries to reuse, failure modes, scaling limits, cost, and a short STRIDE
pass (spoofing, tampering, repudiation, information disclosure, denial of service,
elevation of privilege). Record accept / reject / later; fold accepted ones in.

## 5. Approve and hand off

1. Summarise: components touched/new, key decisions, NFR targets, top risks, open questions.
2. Ask: **"Approve this HLD as final? (yes / changes)"** and who is approving (tech lead).
3. On yes: `tracker.sh set <slug> hld approved --by "<name>"` (`--self` if author),
   `tracker.sh validate <slug>`, commit `hld.md` + `tracker.md` as `docs(<slug>): hld approved`.
4. Next: **`/feature-lld <slug>`**, run by the developer(s) who will build it.
