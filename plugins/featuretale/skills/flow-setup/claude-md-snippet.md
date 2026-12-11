
## Delivery flow (featuretale)

This repo uses the featuretale plugin. Feature design docs and status live in `architectures/`:

- `architectures/_project.md`: commands, base branch, git host and coverage gates. Use these
  commands; don't guess how to build or test.
- `architectures/_service.md`: what this service is for, the APIs and events it exposes,
  what it depends on and the data it owns, with evidence. Read it first to find your way
  around; the code wins where they differ. Update it in the same change when you add or
  remove an API, event, dependency or store.
- `architectures/<slug>/`: `brd.md` → `hld.md` → `lld.md` → `plan.md` → `review.md`, with
  `tracker.md` recording the stage, task status and decisions. Each lives on its
  `feature/<slug>` branch until merge.
- Approved docs are read-only. Change them with `/feature-change <slug>`.
- Never hand-edit `tracker.md`. The featuretale skills update it through the plugin's `tracker.sh`.
- See where everything stands with `/feature-status`.
- Work requests are routed to the matching featuretale skill (conventions §12, setting
  `auto_invoke` in `_project.md`): a new multi-part feature → `/feature-brd`, a contained
  1–3 day change → `/small-change`, a defect → `/fix-bug`, an undecided idea →
  `/feature-idea`, a change to an approved doc → `/feature-change`. Questions and trivial
  edits are handled directly.
