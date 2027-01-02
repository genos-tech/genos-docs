# Project statuses (custom statuses per project)

A project can name, colour and add its own statuses. Tasks:
[MIP-1467](https://genosai.dev/workspace/tasks/project/1/task/2467) (the milestone),
[MIP-2495](https://genosai.dev/workspace/tasks/project/1/task/3598) (phase 3).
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

People read **In progress** for the built-in `WIP`, in the app and in what the server writes for them
(status comments, notices, reports, chat cards). `WIP` stays the stored value: the API, the AI tools,
filters and this file's tables use it.

A label is, in order: the item's `custom_status`, while that row's category equals its `status`;
otherwise the project's default row of that category; otherwise the built-in label.

`drop_stale_custom_status` (run from `save()` of tasks and milestones) clears the pointer when the
category or project changes, so writers that only know `status` stay correct. A queryset
`.update()` skips it; use `update_tasks_recorded`, and readers check the category anyway.

## Rows and who changes them

- Built-in rows (including **Ready**, under Open) are written the first time a project's list
  is changed, not when it is read. A project nobody set up has none and behaves as before.
- **Ready** was called **In Review** until
  [MIP-2602](https://genosai.dev/workspace/tasks/project/1/task/3705): the name changed (Japanese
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

## Quick actions (the preview header buttons)

[MIP-2603](https://genosai.dev/workspace/tasks/project/1/task/3706). A project's
`ProjectStatusAction` rows say "on an item that reads as **before**, offer a button that moves it
to **after**, titled **title**". The task and milestone preview headers show the first enabled
action of the item's current status as a button and the others in a menu beside it. The "Statuses
and automation" dialog edits them on its **Quick actions** tab.

| Before | After | Default title (task / milestone) |
| --- | --- | --- |
| Open, Ready | WIP | Start Task / Start Milestone |
| Open | Ready | Mark Ready |
| WIP | Closed | Complete Task / Complete Milestone |
| Blocked, Pending | WIP | Resume Task / Resume Milestone |
| Closed, Rejected | Open | Reopen |

- **By status, not by category.** An action belongs to one `ProjectStatus` row. A task in the
  team's own "QA" (which counts as WIP) offers only QA's actions: it has no "Complete Task" until
  the team adds one.
- **Titles.** A null `title` is the default one, translated for each viewer; only the pairs above
  have one (`DEFAULT_KEYS` in the api, mirrored in `utils/quickActions.ts`). A typed title shows
  as typed to everyone; "Reset to default title" writes null. Any other pair needs a title.
- **Limits.** One action per (project, before, after); before differs from after; titles up to 24
  characters; up to 30 actions.
- **Hidden, not removed**, while the before or after status is turned off. Deleting a status
  deletes its actions (the delete dialog says how many).
- **Same write as the status picker.** A button picks a status; rules, history, notifications and
  refusals are the picker's. Nothing is offered in an archived project or to a View only share
  (`canAct` on the list endpoint).
- **Seeding.** The defaults are written with the built-in statuses (`ensure_project_statuses`),
  and migration `0310` wrote them for projects that already had statuses. A project that never
  set up statuses has no rows: the api computes its defaults (no Ready), and the editor shows
  them read-only with "Set up statuses".
- **Not for agents.** AI and MCP set statuses directly; no tool knows about quick actions.
- Code: genos-api `origin/services/project_status_actions.py`; genos-frontend
  `components/statuses/QuickStatusButtons.tsx`, `QuickActionsPane.tsx`, `utils/quickActions.ts`,
  `hooks/tasks/useProjectStatusActions.tsx`.

## The Flow tab (the status flow diagram)

[MIP-2623](https://genosai.dev/workspace/tasks/project/1/task/3727). The fourth tab of
"Statuses and automation": a read-only picture of the project's statuses and **only** the moves
its quick actions (solid arrows) and its automation rules (dashed, with the rule's name) make. It
does not draw every possible status change, and nothing is saved from it. Frontend only: it reads
what the dialog already loads for the other three tabs.

- **Boxes** sit in columns by category: Not started, In progress (Blocked and Pending under
  "Waiting"), Finished; a rule that moves a task to another project ends on a dashed box for it
  ("Another project" when the reader is not on it). "New task" and "Any status" are start points
  of rules with those triggers. A status no arrow touches is faded. A turned-off status shows only
  while an enabled rule or action points at it. A project with no statuses set up draws the
  built-ins and the computed default actions.
- **Where a rule starts.** A "status becomes <category>" trigger starts at that category's default
  status. A tag or assignee trigger starts at "Any status", or at the status a
  "custom status is" condition names.
- **Not drawn:** Genos's own moves (open blocker to Blocked, unblocked to Open, merged pull
  request to Closed), and rules that change no status and move nothing (counted in a line with a
  link to Automation). A rule that
  sets the status it starts from is listed in that status's card. Restricting moves is a later,
  separate design.
- **Rules of other projects** (MIP-2670). A rule elsewhere that moves tasks into this project is
  drawn as a dashed box "Arrives from <project>" in a leftmost column (first on a phone), one box
  per source project (the sixth source onward share one "N other projects" box), with a dashed rule
  arrow to the status the task gets: the named custom status, else the default status of the
  category; a rule that sets no status has no arrow and is named in a line under the diagram. The
  frontend reads `GET /api/v2/projects/<id>/automation-rules/incoming/` once per open, only where
  the dialog has the rules (owners and editors). The server lists a rule only when the reader also
  owns or edits its source project, because that is who can read that project's rules in its own
  dialog; other sources leave no trace, not even a count. Turned-off rules show only with "Show
  turned off", these rules get no warnings (their order is the source project's), and the card has
  no Edit button (the rule is changed in its own project). A failed read hides these boxes and
  leaves one quiet line.
- **Warnings** (never blocking), mirrored from the engine: "never runs" (an earlier enabled rule
  covers the same trigger and has no conditions) and "does not run right after" another rule (a
  rule's own change starts no rule). Both mark only what is certain.
- **Turned off** rules and actions are hidden behind "Show turned off"; a rule the engine turned
  off is always drawn, as "needs fix".
- **Desktop and phone.** Left to right on a desktop (the dialog is wider on this tab), top to
  bottom below 900px with icon-only arrow labels. "Diagram | List" gives the same content as
  text, for the keyboard and screen readers. The canvas (`@xyflow/react`) loads when the tab is
  first opened.
- Code: genos-frontend `features/tasks/flow/`: `buildStatusFlow.ts` (the model; keep its trigger
  matching in step with genos-api `automation_rules.trigger_matches`), `layoutStatusFlow.ts`,
  `StatusFlowPane.tsx`, `StatusFlowCanvas.tsx`, `FlowCard.tsx`, `FlowList.tsx`.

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

| `GET /api/v2/projects/<id>/status-actions/` | `actions`, `canManage`, `canAct` |
| `POST` / `PUT` (same URL) | add one (`before_status_id`, `after_status_id`, `title`, `enabled`) / reorder (`order`) |
| `PATCH` / `DELETE` `.../status-actions/<action_id>/` | change or delete one (`title: null` resets it) |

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
