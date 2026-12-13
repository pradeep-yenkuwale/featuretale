---
name: product-design
description: "Product step 2 of 3 in featuretale, run twice (draft, then final after /product-cto and /product-ux): read the approved product.md, work out the use cases and key journeys for each persona, and split the product into features (epics, dependencies, MVP and release slices) in product-design.md; after the /product-cto and /product-ux reviews, fold their findings in, get approval and write one feature seed per feature for /feature-brd. Use when a product document is approved and the founder asks to design the product, list its use cases, break it into features, plan the MVP or releases, or build a roadmap. Not for one feature of an existing product (feature-brd)."
argument-hint: "[product-slug]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - WebSearch
  - WebFetch
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/product.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/product.sh *)
---

# /product-design: use cases and features (product level, step 2)

**Run by:** the founder or product manager; `/product-cto` reviews it from the technical
side and `/product-ux` from the user's side.
**Writes:** `<product home>/<product>/product-design.md`, and on approval
`features/F<n>-<slug>.md`, one seed per feature for `/feature-brd`.

Product level, in order: `/product-planning` → **`/product-design`** (draft) →
`/product-cto` and `/product-ux` (either order) → **`/product-design`** (final, seeds) →
`/feature-brd` in the target repo.

## 0. Rules for this stage

1. **Everything traces.** Every use case names its persona (P) and goal (G) from
   product.md; every feature names its use cases (UC). Nothing is added "because products
   like this usually have it": a feature with no use case is either a missing use case
   (ask) or not needed (drop it).
2. **Outcomes, not screens.** Use cases and features say what a persona can get done.
   UI layout, APIs and schemas belong to the feature's BRD, HLD and LLD later.
3. **Small, shippable features.** One team can build, review and ship each in about 1–4
   weeks. Split anything `XL`. Cross-cutting needs (sign-in, notifications, payments,
   admin, audit) are features of their own, not hidden inside others.
4. **Smallest MVP that proves the core value.** Every MVP feature serves a `must` use case;
   argue for moving the rest to R2. A feature never depends on one in a later slice.
5. **IDs are stable.** UC and F IDs never change or get reused; dropped rows stay, marked
   *dropped* in the Notes or Feature column, with the slice set to `Later`.
6. **Never invent** load figures, compliance rules or vendor facts: ask, research with a
   link, or mark `assumption`.

## 1. Load context and gate

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` §5, §6 and §16.
2. Resolve the product: `$ARGUMENTS`, or `product.sh list` and ask.
   `product.sh status <product>` shows where it stands:
   - product.md not approved → stop: `/product-planning <product>` first.
   - no design, or design `draft` / `stale` and no CTO review yet → **draft** (step 2).
   - design drafted and `cto-review.md` or `ux-design.md` is `draft`, `stale` or missing →
     hand off to whichever is open, `/product-cto <product>` and/or `/product-ux <product>`
     (or the founder skips one: step 4).
   - both reviews `done` or `skipped` and design not approved → **finalise** (step 5).
   - design `approved` → show the summary and seeds; ask whether to change it (step 7).
   - design `stale` → product.md changed after approval: read the log, find what changed,
     update the affected rows, then go through the CTO review again for those parts.
3. Read `product.md` completely. Read `cto-review.md` and `ux-design.md` if they exist.

## 2. Draft use cases and journeys

1. From the personas, jobs to be done, goals and v1 scope, draft the use cases (UC1...)
   with persona, goals and a suggested priority. Check coverage both ways: every persona
   and every goal has at least one use case.
2. For each `must` use case, write the main journey (who does what, what the system does)
   and its edge cases and rules.
3. Interview round 1 (`${CLAUDE_SKILL_DIR}/questions.md`) to confirm, correct and fill gaps.

## 3. Draft features and slices

1. Group the use cases into epics, then split each epic into features (F1...). Add the
   cross-cutting features the journeys need (sign-in, roles, notifications, payments,
   admin, data import, audit, analytics for the goal metrics).
2. For each feature: use cases, slice, dependencies, size estimate; leave *Service / repo*
   empty or a first guess (the CTO review proposes it) and *Ready* empty.
3. Draft the release slices: what each one proves and which goals it moves.
4. Product-wide needs: expected load, platforms, privacy and compliance, availability,
   languages, accessibility. Ask what you can't take from product.md.
5. Interview round 2. Then fill `${CLAUDE_SKILL_DIR}/template.md` into
   `product.sh path <product> design` and run `product.sh check <product>`. Fix every
   finding (or ask the founder) until it passes.
6. `product.sh set <product> design in_review`. Show a short summary and hand off to both
   reviews, in either order: **`/product-cto <product>`** (technical challenge pass,
   `cto-review.md`) and **`/product-ux <product>`** (navigation, journeys, key screens and
   design-system foundation, `ux-design.md`). Neither changes this design.

## 4. While the reviews are pending

Don't approve the design. If the founder wants to go on without one, record why:
`product.sh set <product> cto skipped --reason "<why>"` or `... ux skipped --reason "<why>"`
(each needs its file; write a one-line one saying it was skipped). Say what that risks:
without the CTO review, features that are hard to build, services drawn by guess, missing
spikes; without the UX review, journeys with needless steps, screens each feature
reinvents, no shared design system.

## 5. Finalise after the reviews

1. Read `cto-review.md` and `ux-design.md`. For each CTO challenge, spike, build-vs-buy
   decision and per-feature note, and each UX finding (a journey with too many steps, a
   missing use case or state, a feature to split or move, notes per feature), propose a change: split or merge features, change slices, add a spike or a
   platform feature, set *Service / repo*, mark *Ready*. Interview round 3: the founder
   decides each one (accept, change, reject with a reason, later).
2. Apply the decisions; fill §9 (services and repos) and §10 (review outcomes).
   *Ready* is `yes` for a feature with no open blocker or unanswered spike.
3. Add 3–7 AI suggestions (conventions §6): a smaller MVP, a missing journey or edge case,
   a feature to buy instead of build, a cheaper experiment, an analytics feature for a
   goal metric. Ask accept / reject / later.
4. `product.sh check <product>` must pass.

## 6. Approve and write the seeds

1. Summarise: use cases, features per slice, MVP, services, open risks.
2. Ask exactly: **"Approve this product design as final? (yes / changes)"**. The founder
   approves, never you. On yes: `product.sh set <product> design approved --by "<name>"`
   (`--self` when they run it themselves). The script refuses until the CTO review is done or
   skipped and the check passes.
3. For each feature with Ready = `yes`, write `features/F<n>-<slug>.md` from
   `${CLAUDE_SKILL_DIR}/seed-template.md`: why (personas, use cases, goals), what, scope,
   edge cases, dependencies, the CTO and UX notes for it, open questions. Then run
   `product.sh check <product>` again: it flags ready features without a seed.
4. Next: create the repos the services table names (or open the existing ones), run
   `/flow-setup` there, then `/feature-brd <path to the seed>` per feature, MVP first, in
   dependency order. `/feature-brd` reads the seed and the product docs, so it asks only
   what they don't answer.

## 7. Changing an approved design

`product.sh set <product> design in_review` (the script marks a done CTO review stale),
change it, re-run `/product-cto` for the changed parts (or skip with a reason), approve
again and update the affected seeds. Seeds already in a BRD (`status: brd` or later) are not
rewritten: tell the founder which features need `/feature-change` in their repos.
