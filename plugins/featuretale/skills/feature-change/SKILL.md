---
name: feature-change
description: "Controlled change to an approved featuretale doc (BRD, UX spec, HLD, LLD or plan): records the change and its reason, reopens the stage, marks later stages stale, and updates plan tasks. Use when the user wants to change the requirements, scope, design, API or schema of a feature whose doc is already approved, or asks to edit an approved brd.md, ux.md (or its mockups), hld.md, lld.md or plan.md. Use it instead of editing an approved doc directly."
argument-hint: "<feature-slug> [brd|ux|hld|lld|plan]"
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
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/check-branch.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-change: change an approved doc, on the record

Approved docs are read-only. This skill is the only way to change one.

**Started automatically?** If the user did not type this command, first follow conventions §12 (repo check, `auto_invoke` mode, confirmation) and treat their request as the first answers.

## 1. Load context

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Read `architectures/_project.md` (missing → `/flow-setup`, stop).
3. Resolve the slug (`$ARGUMENTS`, else `find-features.sh` and ask). Be on `feature/<slug>`
   with a clean tree (apart from `tracker.md`).
4. `tracker.sh get <slug>`, and read every doc of the feature.

## 2. Interview

- ★ What needs to change, and why? (one or two sentences; the reason is logged)
- ★ Which doc does it start in? (suggest the earliest affected: a new requirement → BRD;
  a screen, flow, state, copy or UX criterion → UX; a component or vendor change → HLD; an API/schema change → LLD; reorder/split tasks → plan)
- Who asked for it, and who will approve the changed doc?

If the target doc is not yet approved, no change control is needed: tell the user to edit it
through its own stage skill and stop.

## 3. Impact before editing

Work out and show what the change touches before writing anything:

- Downstream docs that become out of date (they will be marked `stale`).
- Plan tasks affected: already `done` tasks whose code must change (→ new tasks),
  `todo` tasks to edit, tasks to add or drop.
- Tests that will need to change (AC and UX ids affected).
- A BRD change that adds UI to a feature whose `ux` is `not_needed`: the UX stage must now
  be written (`/feature-ux`) before the HLD is re-confirmed.

Ask to proceed.

## 4. Apply

1. `tracker.sh log <slug> "CHANGE <doc>: <what> (reason: <why>; requested by <who>)"`.
2. Reopen the stage: `tracker.sh set <slug> <stage> in_review` (needs the earlier stages
   approved; otherwise use `--override` with the user's reason).
3. `tracker.sh stale <slug> --from <stage>`. Every later stage that was started becomes `stale`.
4. Edit the doc. Add an entry to a **Change history** section at the end of that doc
   (date, what, why, who). Don't rewrite unrelated sections.
5. If the plan is affected and `plan` is the changed doc: edit tasks in `plan.md` and the
   tracker (`tracker.sh task <slug> <Tn> todo --title "..."` for new or reset tasks). If the
   plan is only stale, list the task changes as proposals inside `plan.md` under
   **Pending changes** for the plan owner to confirm when re-approving.
6. Show a diff summary and ask: **"Approve this <stage> change as final? (yes / changes)"**.
   On yes: `tracker.sh set <slug> <stage> approved --by "<name>"`, `tracker.sh validate <slug>`,
   commit as `docs(<slug>): change <stage>: <short what>`.

## 5. Hand off

Say which stale stages must be re-confirmed, in order, and the command for the first one
(e.g. `/feature-lld <slug>` re-confirms the LLD; it will offer to update and re-approve).
Execution can't continue while `plan` or `execution` is stale.
