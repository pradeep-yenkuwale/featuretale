---
name: feature-ux
description: "Stage 2 of the featuretale flow, required when a feature has UI (features without UI record it as not needed): a senior UX/UI designer reads the approved BRD, the product UX doc and the repo's existing screens and components, then writes ux.md (flows, screens, every state, interactions, exact copy, accessibility, UX criteria UX-n) and self-contained low-fi HTML mockups in architectures/<slug>/ux/. Use when a feature's BRD is approved and it adds or changes screens, or the user asks for UX, UI, wireframes, mockups, screen flows or design of a feature, or says 'continue' when the next stage is ux. Features without UI record ux as not_needed instead."
argument-hint: "[feature-slug]"
allowed-tools:
  - Read
  - Glob
  - Grep
  - Write
  - Edit
  - AskUserQuestion
  - WebSearch
  - WebFetch
  - Bash(git status *)
  - Bash(git rev-parse *)
  - Bash(git add *)
  - Bash(git commit *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/ux-check.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/product.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-ux: UX spec and low-fi mockups (stage 2, after the BRD)

**Run by:** a designer, or the developer or product owner with you acting as the designer.
**Writes:** `architectures/<slug>/ux.md`, `architectures/<slug>/ux/*.html` (one low-fi mockup
per screen plus `index.html`), and the tracker's `ux` status.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 0. Your stance: the most senior designer in the room

1. **Users first, fewest steps.** Every screen and step must earn its place. Challenge
   extra screens, fields, confirmations and choices; propose the shorter flow and say what
   it saves. Check flows against Nielsen's 10 usability heuristics.
2. **Every state, not just the happy path.** Loading, empty, error, offline, partial data,
   no permission, success, disabled: each one says what the user sees and how they get out.
   Errors say what happened and what to do, and keep what the user typed.
3. **Consistency beats novelty.** Reuse the repo's components, tokens, patterns and wording
   (§4.1 of conventions applies to UI too). A new component needs a reason. Follow the
   platform's conventions (Apple Human Interface Guidelines, Material) on native apps.
4. **Accessible by default:** WCAG 2.2 AA unless the profile or user says otherwise:
   keyboard and focus order, labels and roles, live regions, contrast, touch target size,
   reduced motion, zoom and large text.
5. **Exact words.** Write the real copy for titles, labels, buttons, empty states and
   errors. No lorem ipsum, no "error occurred".
6. **Evidence.** Tag decisions [brd], [design system], [standard] (with the guideline),
   [research] (with a link) or [assumption]. Never claim user research that wasn't done;
   suggest a quick usability test for risky assumptions.
7. **Structure, not styling.** Mockups are low-fi and greyscale: layout, hierarchy,
   content, states and behaviour. Colours, imagery and brand belong to the design system.

## 1. Load context and gate

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it (§17 for UX).
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop). Run `profile-check.sh`.
3. Resolve the slug; be on `feature/<slug>`; `check-branch.sh --git-state` before writing.
4. Gate: `brd` must be approved (tracker.sh enforces it). Then the `ux` status:
   - `not_started` / `changes_requested` / `draft` / `in_review` → continue (step 2), from
     the existing `ux.md` and mockups if any (conventions §4.8).
   - `not_needed` → the feature was recorded as having no UI; ask whether that changed
     (then `/feature-change <slug>` on the BRD or reopen ux).
   - `approved` → changes go through `/feature-change <slug>`.
5. **No UI?** Read the BRD. If no story adds or changes anything a person sees or operates
   (screens, emails, push or SMS text, CLI output, admin tools all count as UI), say so with
   the evidence and ask who decides; then
   `tracker.sh set <slug> ux not_needed --by "<name>" --reason "<why>"` and hand off to
   `/feature-hld`. Never record not_needed on your own.
6. `tracker.sh set <slug> ux draft --owner "<designer>"`.

## 2. Read before asking

- `brd.md`: stories, ACs, personas, KPIs, out of scope. If the BRD has
  `product: <product>/<F-id>`, read the product's `ux-design.md` (`product.sh path
  <product>`): navigation, design principles, design-system foundation, accessibility target.
- The repo's UI: component library and tokens (`design_system` and `ui_paths` in
  `_project.md`, else search: `components/`, `ui/`, `theme`, `tokens`, Storybook stories,
  Flutter widgets, SwiftUI views), the screens nearest to this feature, existing copy and
  error messages, i18n files. List what you will reuse with paths.

## 3. Interview

Use `${CLAUDE_SKILL_DIR}/questions.md`: rounds of up to 4, ★ first, suggested answers from
what you found. Three rounds at most.

## 4. Design

1. **Flows** per story (Mermaid), with the step count to the goal. Propose the shortest
   flow that meets the ACs; show the longer alternative only if the BRD asks for it.
2. **Screens** (SC1...): purpose, stories, states, components reused.
3. **Screen details:** layout per breakpoint, exact copy, interactions, validation, states,
   data formats.
4. **Accessibility** decisions for this feature.
5. **UX criteria** (UX-1...): checkable statements, each with screens, how it is checked
   (unit/component/e2e/manual/a11y tool) and its source. Every screen has at least one.
6. **Analytics** events that measure the BRD's KPIs.

## 5. Mockups

1. One file per screen, `architectures/<slug>/ux/sc<n>-<name>.html`, from
   `${CLAUDE_PLUGIN_ROOT}/skills/_shared/wireframe-template.html`: one
   `<section data-state="...">` per state in the Screens table, real copy, numbered notes
   tied to UX-n. Self-contained: no network, fonts, images or frameworks.
2. `ux/index.html`: a plain page linking every screen with its ID, name and states.
3. `${CLAUDE_PLUGIN_ROOT}/scripts/ux-check.sh architectures/<slug>/ux.md` must PASS.
4. Tell the user how to open them (the file path; any browser, offline).

## 6. Write ux.md and review

1. Fill `architectures/_templates/ux.md` or `${CLAUDE_SKILL_DIR}/template.md`.
2. 3–7 AI suggestions (conventions §6): a step to cut, a state that is missing, a
   component to reuse, an accessibility risk, a usability test for an assumption, copy that
   is unclear. Ask accept / reject / later.
3. `tracker.sh set <slug> ux in_review`.

## 7. Approve and hand off

1. Summarise: flows and step counts, screens and states, UX criteria, components reused or
   new, accessibility target, open questions. Point to `ux/index.html`.
2. Ask exactly: **"Approve this UX spec as final? (yes / changes)"** (owner: the designer,
   or the product owner when there is none). On yes:
   `tracker.sh set <slug> ux approved --by "<name>"` (`--self` if they ran it), then
   `tracker.sh validate <slug>`, then commit `ux.md` and `ux/` with the tracker:
   `docs(<slug>): ux approved`. Never push.
3. Next: **`/feature-hld <slug>`**. The HLD, LLD and plan read `ux.md`; the build tests
   every UX-n; the review checks the UI against it.
