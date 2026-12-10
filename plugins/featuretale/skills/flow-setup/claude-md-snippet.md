
## Delivery flow (featuretale)

This repo uses the featuretale plugin. Feature design docs and status live in `architectures/`:

- `architectures/_project.md`: commands, base branch, git host and coverage gates. Use these
  commands; don't guess how to build or test.
- `architectures/<slug>/`: `brd.md` → `hld.md` → `lld.md` → `plan.md` → `review.md`, with
  `tracker.md` recording the stage, task status and decisions. Each lives on its
  `feature/<slug>` branch until merge.
- Approved docs are read-only. Change them with `/feature-change <slug>`.
- Never hand-edit `tracker.md`. The featuretale skills update it through the plugin's `tracker.sh`.
- See where everything stands with `/feature-status`.
