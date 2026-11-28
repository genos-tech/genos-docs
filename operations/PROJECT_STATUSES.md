# Project statuses (custom statuses per project)

A project can name, colour and add its own statuses. Tasks:
[MIP-1467](https://app.genosai.dev/workspace/tasks/project/1/task/2467) (the milestone),
[MIP-2495](https://app.genosai.dev/workspace/tasks/project/1/task/3598) (phase 3).
Pull requests: phase 1 [genos-api #1329](https://github.com/genos-tech/genos-api/pull/1329),
[genos-api #1333](https://github.com/genos-tech/genos-api/pull/1333) and
[genos-frontend #1443](https://github.com/genos-tech/genos-frontend/pull/1443); phase 2 (Rejected,
agents and MCP) [genos-api #1334](https://github.com/genos-tech/genos-api/pull/1334) and
[genos-frontend #1444](https://github.com/genos-tech/genos-frontend/pull/1444); phase 3
[genos-api #1365](https://github.com/genos-tech/genos-api/pull/1365) and
[genos-frontend #1464](https://github.com/genos-tech/genos-frontend/pull/1464).

## The model in one line

`status` on a task or milestone stays one of the system values (the **category**: Open, WIP,
Blocked, Pending, Closed, Rejected, plus Deleted as a tombstone). Every automation reads and writes
the category. `custom_status` points at a `ProjectStatus` row of that category that says what to
call it in this project.

A label is, in order: the item's `custom_status`, while that row's category equals its `status`;
otherwise the project's default row of that category; otherwise the built-in label.

`drop_stale_custom_status` (run from `save()` of tasks and milestones) clears the pointer when the
category or project changes, so writers that only know `status` stay correct. A queryset
`.update()` skips it; use `update_tasks_recorded`, and readers check the category anyway.

## Rows and who changes them

- Built-in rows (including **Ready**, under Open) are written the first time a project's list
  is changed, not when it is read. A project nobody set up has none and behaves as before.
- **Ready** was called **In Review** until
  [MIP-2602](https://app.genosai.dev/workspace/tasks/project/1/task/3705): the name changed (Japanese
  着手可: checked and OK to start; it still counts as Open). Its `builtin_key` is still
  `In Review`, the identifier code matches on; `builtin_name` (api) and `builtinName` (frontend)
  give the name. Migration `0308` renamed only rows that still had the old name, and skipped a
  project that already had a status called "Ready" (that project keeps "In Review"). History
  entries keep the name they recorded. Agents may still say "In Review" for the built-in.
- Any member reads; the owner or an editor writes; an archived project is read only.
- Turning off is archiving: Open, Closed and Blocked cannot be turned off (automations write them).
  Tasks keep a turned-off status; pickers do not offer it.
- Code: genos-api `origin/services/project_statuses.py`, `ProjectStatus` in
  `origin/models/project/prj_models.py`.

## Milestones

`MilestoneMaster.custom_status` works like a task's. `sync_backing_task` mirrors it onto the
backing task row; the backing task cannot be given one directly (`milestone_status` refusal).
The app shows the name on milestone rows, cards, pickers and starred milestones.

## API

| Call | What it does |
| --- | --- |
| `GET /api/v2/projects/<id>/statuses/` | `statuses`, `canManage`, `boardColumnsPerStatus` |
| `POST` (same URL) | add one |
| `PUT` (same URL) | reorder; an empty `order` writes the built-ins ("set up") |
| `PATCH` (same URL) | `{"board_columns_per_status": bool}` (turning it on writes the built-ins) |
| `PATCH` / `DELETE` `.../statuses/<status_id>/` | rename, recolour, default, turn off, delete with a replacement |

Task and milestone writes take `custom_status` (an id); picking one also sets its category.
Agents and MCP use status **names** (see `MCP_SERVER.md`).

## The app (phase 3)

- **One board column per status** (off by default, per project, shared by everyone; the switch is
  at the top of the Statuses tab). Columns keep the board's category order, each category's
  statuses in the project's order. A card sits in its status, else the category's default, else
  its first status that is on, else the plain category column (drawn when a category has no status
  on). A turned-off status and Rejected have a column only while they hold cards. Dropping on a
  status column writes that status; with the option off the board is unchanged.
  Code: `utils/boardStatusColumns.ts`, `components/board/`.
- **Status filter** in the task table: categories with their statuses under them. The match is a
  union: the effective category is picked, or the status the task reads as is. Picks are stored as
  `statusIds` next to the `status` labels (local storage and saved filters). A deleted status is
  dropped from a stored selection once the list is read; a turned-off one stays while selected.
  Projects without statuses keep the flat menu. Code: `utils/statusFilter.ts`,
  `components/table/StatusFilterGroupedMenu.tsx`.

## Not covered

Search and the lazy task load work on categories only. A teammate's change to the board option
reaches an open board on the next load of the project's statuses.
