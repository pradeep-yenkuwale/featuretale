---
name: feature-brd
description: "Stage 1 of the featuretale flow: interview the owner and write the BRD (problem, users, KPIs, scope, user stories, acceptance criteria) and tracker.md on a new feature/<slug> branch. Use when the user wants a new feature or capability that spans several components, needs product decisions, or takes more than a few days: 'build a feature for...', 'we need X for our users', 'write the requirements for...', or when an idea in architectures/_ideas is ready. Not for a contained 1-3 day change (small-change) or a defect (fix-bug)."
argument-hint: "[feature-name or slug]"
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
  - Bash(git add *)
  - Bash(git commit *)
  - Bash(git mv *)
  - Bash(git ls-files *)
  - Bash(mv *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/product.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-brd: Business Requirement Document (stage 1)

**Run by:** anyone: a product owner, a BA, or a solo developer acting as owner.
**Writes:** `architectures/<slug>/brd.md`, `architectures/<slug>/tracker.md`, branch `feature/<slug>`.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md`. If it is missing, ask the user to run `/flow-setup`
   first and stop (or log an override if they type `override`).
3. Read the repo README and skim `architectures/` for related features, so you don't ask
   what is already written down.
4. List `architectures/_ideas/*/idea.md` (written by `/feature-idea`). Ideas with
   `status: ready` are candidates for the slug in §2.
5. **Product seed.** If `$ARGUMENTS` is a path to a feature seed (`.../features/F<n>-<slug>.md`
   written by `/product-design`), or the user names a planned product feature, read the seed,
   then `product.md`, `product-design.md` and `cto-review.md` in the same product folder
   (`product.sh path <product>`). Check that the seed's `target` is this repo; if not, say
   which repo it belongs to and ask. Use the seed's title for the slug in §2.

## 2. Slug and branch

1. Take the feature name from `$ARGUMENTS`. If it matches an idea slug, use that idea.
   If empty and ready ideas exist, offer them (title and slug) plus "new feature";
   otherwise ask for a one-line feature name.
2. Propose a slug (kebab-case, 3–5 words, no ticket number), validate it with
   `${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh --slug <slug>`, and ask the user to
   confirm or edit it. Warn that the slug never changes after this point.
3. If `architectures/<slug>/brd.md` exists (on this branch, or `check-branch.sh --exists feature/<slug>`
   finds the branch), show `tracker.sh get <slug>` and ask: **resume** the draft,
   **revise** it (only if `brd` is not approved; otherwise point to `/feature-change`), or
   **stop**.
4. Otherwise ask: "Create `feature/<slug>` from `<base>` now?" On yes, after
   `check-branch.sh --clean` passes (or the user says to carry the changes over), run
   `git switch -c feature/<slug> <base>`. Base comes from `git-host.sh base`.
5. Ask who the owner is (default: the person running the skill) and an optional ticket
   id, then run `tracker.sh init <slug> --owner "<owner>" [--ticket <id>]`.
6. **Idea.** If `architectures/_ideas/<idea-slug>/idea.md` exists for this feature (the
   same slug, or the idea the user picked if they changed the slug), move it to
   `architectures/<slug>/idea.md` on the new branch: `git mv` if
   `git ls-files --error-unmatch` shows it is tracked, else `mv`. Set its `status:` to
   `promoted`, run `tracker.sh log <slug> "idea.md moved from _ideas/<idea-slug>"`, and
   commit it with the BRD in §6.

## 3. Interview

If there is a product seed, treat it like an approved source: the problem, personas, use
cases and goal metrics come from it and the product docs (cite them as "from product.md
G1"), the scope and edge cases are the starting point, and the CTO notes go to the
constraints. Turn the use-case journeys into user stories and acceptance criteria and ask
only what the seed leaves open. Put `product: <product>/<F-id>` in the BRD front matter.

If there is an `idea.md`, read it first and treat what it covers as answered: Problem,
Users, Success signals (as KPI candidates, still needing targets), Chosen direction and
MVP (as the scope direction; rejected options are candidates for Out of scope), Known
constraints, and Open questions. Tell the user what you took from it, and ask only what is
still missing. Don't copy idea text into the BRD as confirmed fact without the owner
agreeing.

Use `${CLAUDE_SKILL_DIR}/questions.md`. Rounds of ≤ 4, ★ first, suggested answers on every
question, max 3 rounds. If the runner is not the product owner, record the owner's name
and leave owner-only questions under **Open questions** addressed to them.

## 4. Produce

1. Template: `architectures/_templates/brd.md` if it exists, else `${CLAUDE_SKILL_DIR}/template.md`.
2. Write `architectures/<slug>/brd.md`. Give every user story an id (`US-1`) and every
   acceptance criterion an id (`AC-1`, `AC-2`, ... unique across the BRD) in Given/When/Then
   form. Later stages and tests reference these ids.
3. KPIs need a number and a measurement source. If the user gave none, put the KPI under
   Assumptions with "target TBD", never invent a number.
4. `tracker.sh set <slug> brd in_review`.

## 5. AI suggestions

Add 3–7 suggestions (format in conventions §6). For a BRD, look for: missing edge-case
stories, unmeasurable KPIs, accessibility and localisation gaps, abuse and misuse cases,
analytics events, empty/error/offline states. Ask the user to mark each
accept / reject / later; fold accepted ones into the BRD.

## 6. Approve and hand off

1. Summarise: problem, users, KPIs, scope in/out, number of stories and ACs, open questions.
2. Ask: **"Approve this BRD as final? (yes / changes)"** and who is approving.
3. On yes: `tracker.sh set <slug> brd approved --by "<name>"` (add `--self` if the approver
   is the author), then `tracker.sh validate <slug>`, then commit `brd.md` + `tracker.md`
   (and the moved `idea.md`, if any):
   `docs(<slug>): brd approved`. Never push.
   From a product seed: also `product.sh seed <product> <F-id> brd --repo <repo name> --feature <slug>`.
4. **UI or not.** Ask: "Does this feature add or change anything people see or operate:
   screens, emails, notification text, admin tools, CLI output?" (suggest the answer from
   the stories).
   - **Yes** → next: **`/feature-ux <slug>`** (required before the HLD), owned by the
     designer, or the product owner when there is none.
   - **No** → the owner confirms, then
     `tracker.sh set <slug> ux not_needed --by "<name>" --reason "<why, e.g. backend only:
     a new event consumer>"`, and next: **`/feature-hld <slug>`**, owned by the tech lead or
     architect. The review flags UI files changed under a `not_needed` UX stage.
