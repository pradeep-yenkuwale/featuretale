---
name: feature-idea
description: "Shape a rough, undecided product idea into 3-5 options (value, effort, risks, MVP) and write architectures/_ideas/<slug>/idea.md, with no branch and no approval gate. Use when the user is exploring or brainstorming rather than asking for a build: 'I have an idea...', 'what if we...', 'how could we...', 'should we build...', 'give me options for...'. Not for a decided feature with known requirements (feature-brd) or a concrete small change (small-change)."
argument-hint: "[rough idea]"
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
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-idea: shape a rough idea (optional, before stage 1)

**Run by:** anyone with a rough idea that isn't shaped yet.
**Writes:** `architectures/_ideas/<slug>/idea.md`. No tracker, no branch, no approval gate:
many ideas never become features.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow §4.1 (profile),
   §5 (interview) and §6 (suggestions). Stage gating (§4.2–4.6) does not apply here.
2. Read `architectures/_project.md`. If it is missing, ask the user to run `/flow-setup`
   first and stop.
3. List `architectures/_ideas/*/idea.md` and `find-features.sh`. If an existing idea or
   feature looks like the same thing, show it and ask: **resume** that idea, **start a new
   one** anyway, or **stop**.

## 2. Interview

Use `${CLAUDE_SKILL_DIR}/questions.md`: one round of ≤ 4 questions, ★ first, suggested
answers on every question, a second round only to clarify vague ★ answers. Take the rough
idea from `$ARGUMENTS` if given and don't ask for it again.

## 3. Research

1. **Codebase.** Grep and Glob for modules, APIs, data models and patterns that could be
   reused or that the idea would touch. Note each with its path. Say plainly when nothing
   relevant exists.
2. **Comparable products.** Only if WebSearch is available: look at how 2–4 comparable
   products solve the problem (include any the user named). Record each with its source
   URL. If web search is not available, say so and skip this step; never describe a
   product's behaviour from memory as if you had checked it.

## 4. Options

1. Generate **3–5 distinct approaches**, not variations of one. Include at least one
   minimal option (the smallest thing that tests the idea). For each: summary, value,
   effort (`S` hours–days / `M` 1–2 weeks / `L` more), main risks, and the MVP version.
   Base effort on what the codebase research found, and mark it as an estimate.
2. Show them as a table and ask the user to **pick one, combine several, or ask for
   another round**. For every option not chosen, ask for (or propose) a one-line reason.
3. Propose a slug for the chosen direction (kebab-case, 3–5 words, no ticket number),
   check it with `${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh --slug <slug>`, and ask
   the user to confirm or edit it. Tell them `/feature-brd` will reuse it.

## 5. Produce

1. Template: `architectures/_templates/idea.md` if it exists, else `${CLAUDE_SKILL_DIR}/template.md`.
2. Write `architectures/_ideas/<slug>/idea.md` with Problem, Users, Success signals,
   Options considered, Chosen direction, Rejected options + why, Open questions and
   Suggested slug. Unanswered items go to Open questions, never into the doc as fact.
   Success signals are directions ("fewer support tickets about X"); numeric KPI targets
   are set in the BRD.
3. Add 3–5 AI suggestions (conventions §6): what to validate first, cheaper experiments,
   risks the options share, people to talk to. Ask accept / reject / later.
4. Set `status: ready` in the front matter (or `parked` / `dropped` if the user decides
   not to go ahead; dropped ideas stay in `_ideas/` for reference).

## 6. Hand off

1. Summarise in 5–10 lines: problem, chosen direction, MVP, open questions.
2. Ask whether to commit the idea on the current branch (`docs(ideas): <slug>`). Commit
   only on yes, check `git status` first, and never push.
3. Next: **`/feature-brd <slug>`**. It reads `idea.md`, asks only what is still missing,
   and moves the file into `architectures/<slug>/` when it creates `feature/<slug>`.
