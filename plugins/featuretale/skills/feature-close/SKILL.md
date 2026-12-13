---
name: feature-close
description: Close out a featuretale feature after its PR/MR has merged. Marks the tracker done, writes release notes from the BRD and commits, lists feature flags to remove later, and updates the project profile if the architecture changed.
argument-hint: "[feature-slug]"
disable-model-invocation: true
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
  - Bash(git pull *)
  - Bash(git log *)
  - Bash(git show *)
  - Bash(git rev-parse *)
  - Bash(git merge-base *)
  - Bash(git add *)
  - Bash(git commit *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/tracker.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/find-features.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/git-host.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/profile-check.sh *)
  - Bash(${CLAUDE_PLUGIN_ROOT}/scripts/product.sh *)
  - Bash(sh ${CLAUDE_PLUGIN_ROOT}/scripts/*)
---

# /feature-close: after the PR/MR merges

## 1. Load context and gate

1. Read `${CLAUDE_PLUGIN_ROOT}/skills/_shared/conventions.md` and follow it.
2. Resolve the slug (`$ARGUMENTS`, else `find-features.sh` and ask).
3. Find the merged state: the feature folder must now be on the base branch
   (`git-host.sh base`). Ask before switching to the base branch and pulling it
   (`git switch <base>`, `git pull --ff-only`), and only with a clean tree.
4. Confirm the merge: `git log <base> --oneline` contains the feature's commits (or a
   merge/squash commit referencing `feature/<slug>`). If not merged, say so and stop.
5. Gate: `review` must be `approved` (else stop, or override with reason).

## 2. Interview

- ★ Who is closing it, and what release/version did it ship in (if known)?
- Is the feature flag (if any) already fully rolled out? When can it be removed?

## 3. Produce

1. **Release notes:** add `architectures/<slug>/release-notes.md`, written for users and
   support. Base it on the BRD (problem, stories in plain language, known limitations from
   scope-out) and the feature's commits (`git log --oneline` for the feature range). No
   internal jargon, no claims that the docs and commits don't support.
2. **Flags to remove:** list every feature flag from `lld.md` §config with its current
   default and a removal condition. Add them to the release notes under
   "Cleanup follow-ups" and offer them as ticket titles.
3. **Project profile and service context:** if the HLD added a service, data store, command
   or module, propose the `_project.md` edits (show the diff) and apply on yes, updating
   `updated:`. Check that the merged `architectures/_service.md` lists what the feature
   added (it should already, from the build step, conventions §15); if a row is missing,
   propose it with its evidence and apply on yes.
4. `tracker.sh close <slug> --by "<name>"` → `current_stage: done`, then
   `tracker.sh validate <slug>`.
   If the BRD has `product: <product>/<F-id>` (a feature planned with `/product-design`):
   `product.sh seed <product> <F-id> done`, and name the next seeds in that product that
   depended on it.
5. Commit on the base branch only if the user agrees (`docs(<slug>): close feature`).
   Otherwise suggest a small branch/MR for these docs. Never push.

## 4. Hand off

Summarise: shipped in, release notes path, flags to clean up, profile changes. The feature
folder stays on the base branch as the permanent record of its design and decisions.
