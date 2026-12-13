---
name: product-planning
description: "Product step 1 of 3 in featuretale (then /product-design): listen to a founder's problem statement or product idea, interview them in rounds, and write product.md (problem and evidence, target users and personas, jobs to be done, alternatives, value proposition, business model, measurable goals, first-release scope, constraints, risks and assumptions) on this machine, before any repository exists. Use when someone wants to build a whole new product or startup: 'I want to build an app for...', 'my startup idea is...', 'help me plan a product', 'write a product document'. Not for one feature of an existing product (feature-idea or feature-brd)."
argument-hint: "[product idea or product-slug]"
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

# /product-planning: the product document (product level, step 1)

**Run by:** the founder, or someone acting for them (a product manager, an advisor).
**Writes:** `<product home>/<product>/product.md` and `log.md`, on this machine, not in a
repository: a product is planned before it has repos. `/product-design` reads it next.

Product level, in order: **`/product-planning`** → `/product-design` (draft) →
`/product-cto` and `/product-ux` → `/product-design` (final, writes one seed per feature)
→ `/feature-brd` and `/feature-ux` in the target repo, once repos exist.

## 0. Rules for this stage

1. **The founder owns every answer.** You listen, ask, structure and challenge; you never
   decide the product, the market or the numbers for them.
2. **Tag every claim** in the doc: **[founder]** (they said it), **[research]** (you
   checked it, with the link next to it), **[assumption]** (not yet tested; also in the
   Assumptions table). The Evidence column of the Target users and Goals tables says
   `founder`, `research <link>` or `assumption`; `product.sh check` reads it.
3. **Never invent facts.** No market sizes, competitor features, prices, user counts or
   regulations from memory. With WebSearch, check and cite. Without it, write the question
   under Open questions.
4. **Problems before features.** If the founder starts from features ("it has a chat and a
   map"), ask what problem each one solves for whom and record the problem; the features
   wait for `/product-design`.
5. **Challenge vague answers** once, kindly: "everyone" → which first group? "fast" → how
   fast, measured how? "cheap" → compared with what?

## 1. Load context

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` §5 (interview), §6 (AI
   suggestions) and §16 (product level). Repository rules (profile, branches, tracker) do
   not apply at this level.
2. Product home: `${CLAUDE_PLUGIN_ROOT}/scripts/product.sh home`. On first use, show the
   folder and ask whether to keep it or use another (`product.sh home --set <folder>`).
   Suggest a folder that is backed up or synced.
3. `product.sh list`. If a product with a similar name exists, show its status and ask:
   **resume** it, **start a new product**, or **stop**.

## 2. Listen first

Take the founder's idea from `$ARGUMENTS` or ask for it in their own words: "Tell me about
the product and the problem behind it; as long or short as you like." Don't interrupt with
structure. Then play it back in 3–5 lines (problem, who, idea, what's unclear) and ask
whether you got it right.

## 3. Name the product

Propose a product slug (kebab-case, 2–4 words, e.g. `clinic-booking`) and a working title;
the founder confirms or edits them. Then `product.sh init <product>`.

## 4. Interview

Use `${CLAUDE_SKILL_DIR}/questions.md`: rounds of up to 4 questions, ★ first, suggested
answers built from what the founder already said. Skip what is already answered and say
what you took from it. Four rounds at most; what is still open goes to Open questions.

From the answers:

- **Personas** (P1, P2...): propose them, one per distinct role and context; the founder
  confirms. Buyers and admins count when they differ from users.
- **Goals** (G1, G2...): each one measurable (metric, target, timeframe). Propose metrics;
  the founder sets the numbers, or the target is written as `[assumption]` to validate.
- **Assumptions** (A1, A2...): each with what happens if it is wrong and the cheapest way to
  test it.

## 5. Research (only with WebSearch)

Check what the founder can't easily know and you can: 3–5 alternatives and how they price
and position, rules that apply (health data, payments, children, privacy law in the first
market), and signs of demand. Cite every source. Say plainly when you could not check
something. Research informs the founder's decisions; it never overrides them.

## 6. Write product.md

1. Fill `${CLAUDE_SKILL_DIR}/template.md` into `product.sh path <product> product`. Keep the
   IDs (P, G, A) and the table headers: `/product-design` and `product.sh check` read them.
2. Unanswered items go to Assumptions or Open questions, never into the doc as fact.
3. Add 3–7 AI suggestions (conventions §6): the riskiest assumption to test first, a
   smaller first release, a sharper first segment, a cheaper experiment, a missing persona
   (admin, support, partner), a regulation to check. Ask accept / reject / later.
4. `product.sh set <product> product in_review`.

## 7. Approve

1. Summarise in 5–10 lines: problem, first segment, value, goals, v1 scope, biggest risk.
2. Ask exactly: **"Approve this product document as final? (yes / changes)"**. The founder
   approves, never you. On yes: `product.sh set <product> product approved --by "<name>"`
   (`--self` when the founder is running it themselves).
3. Next: **`/product-design <product>`**. Suggest testing the riskiest assumption in
   parallel; design work doesn't need to wait for it.

**Changing it later.** Editing an approved product.md: `product.sh set <product> product
in_review`, edit, approve again. If the design was approved, the script marks it stale and
`/product-design` must re-check it.
