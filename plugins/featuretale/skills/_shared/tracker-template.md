---
feature: {{slug}}
branch: feature/{{slug}}
ticket: "{{ticket}}"
owner: "{{owner}}"
created: {{date}}
current_stage: brd
stages:
  brd: { status: draft, owner: "{{owner}}", approved_by: "", self_approved: false, date: "{{date}}" }
  ux: { status: not_started, owner: "", approved_by: "", self_approved: false, date: "" }
  hld: { status: not_started, owner: "", approved_by: "", self_approved: false, date: "" }
  lld: { status: not_started, owner: "", approved_by: "", self_approved: false, date: "" }
  plan: { status: not_started, owner: "", approved_by: "", self_approved: false, date: "" }
  execution: { status: not_started, tasks_done: 0, tasks_total: 0, date: "" }
  loadtest: { status: not_started, owner: "", approved_by: "", self_approved: false, date: "" }
  review: { status: not_started, owner: "", approved_by: "", self_approved: false, date: "" }
---

# Tracker: {{slug}}

> Managed by featuretale. Change the YAML above and the Tasks table only through
> `scripts/tracker.sh`. Do not hand-edit statuses.

## Tasks

| ID | Task | Owner | Status | Commit | Notes |
| --- | --- | --- | --- | --- | --- |

## Decisions & changes log

- {{date}} Tracker created by {{owner}}.
