# Project automation rules and their guards

"If X happens to a task or milestone in this project, do Y": move it to another project,
set a status, assign it or add a tag. Task:
[MIP-2496](https://app.genosai.dev/workspace/tasks/project/1/task/3599). Engine and REST API:
[genos-api #1335](https://github.com/genos-tech/genos-api/pull/1335); notices:
[genos-api #1343](https://github.com/genos-tech/genos-api/pull/1343) and
[genos-frontend #1448](https://github.com/genos-tech/genos-frontend/pull/1448).

**Status (2026-11-28):** the rules run and have a REST API; their screen is the
rule builder of [genos-frontend #1453](https://github.com/genos-tech/genos-frontend/pull/1453)
([MIP-2499](https://app.genosai.dev/workspace/tasks/project/1/task/3602)). Rules act on tasks or,
with `applies_to: milestone`, on milestones
([genos-api #1347](https://github.com/genos-tech/genos-api/pull/1347)). The screen writes both
([genos-frontend #1482](https://github.com/genos-tech/genos-frontend/pull/1482),
[MIP-2547](https://app.genosai.dev/workspace/tasks/project/1/task/3650)). Rules can
trigger on and set **Rejected**, also through a custom status of that category
([MIP-2525](https://app.genosai.dev/workspace/tasks/project/1/task/3628)).

Code: `origin/services/automation_rules.py` (what a rule may say, the guards),
`automation_engine.py` (running them), `automation_milestones.py` (what differs
for a milestone), `automation_notice.py` (what people are
told), `origin/models/task/automation_models.py`.

## The screen

The project's "…" menu → **Statuses and automation** → **Automation** tab (owner and editors).
A rule is written as one sentence (When / If / Then). **Every save and every turn-on goes through
the dry run**, which is asked with the unsaved definition, so it is judged for the person looking:
they are who the rule will run as. Turning a rule off needs no preview and no plan. A rule whose
destination the viewer is not on is not named and can only be turned off or deleted. When the
destination project's row is gone, nobody is shown the values that belonged to it (its custom status,
assignee, tag and the full reason), and saving the rule keeps none of them unless it sends them
(MIP-2559).

## A rule

- **Trigger:** task created, status changed to, tag added, assignee changed.
- **Conditions** (all must hold): tag, assignee, reporter, priority, milestone,
  custom field, custom status. A condition naming something the project no
  longer has is false, whatever its operator.
- **Actions:** move to a project, set a status (never Deleted), assign, add a tag.
- Rules are tried in order; **the first that matches is the only one that acts**.
- A project holds at most 50 rules, each at most 10 conditions.

## Running

A matching change writes a `pending` `AutomationRun` in the same transaction.
The task is evaluated once the writer has finished (end of request, end of an
agent batch, or the schedule tick for anything left behind), under a row lock,
so a run is applied once. Changes older than 24 hours are dropped.

These do **not** set rules off: sub-tasks riding a move, milestone and sprint
moves, the automatic Open / Blocked flip, imports, the undo of an agent write,
turning a task into a milestone, unfinished drafts, and anything a rule itself
wrote.

## Milestone rules

A rule says `applies_to: milestone` (the default is `task`).

- Triggers and conditions read the milestone's **own** status, tags and
  assignees. A condition cannot use "milestone".
- A move takes the milestone with its **whole sub-tree**, through the same code
  as a move by hand: the sprint and folder go, and every assignee in the
  sub-tree is checked against the destination.
- Assign replaces **all** of the milestone's assignees with the one person.
- At most **200 tasks** under the milestone; a bigger one is refused
  (`too_many_tasks`) and nothing moves.
- At most **2 applied runs per milestone per hour**.
- A sub-tree holding a task of another project is refused.
- At most 2 milestones are acted on per request; the schedule tick takes the rest.

Task and milestone rules do not cross: a task rule never reacts to a milestone,
nor the other way round.

## Guards

Checked when a rule is saved and again every time it runs.

| Guard | What it stops |
| --- | --- |
| Plan | Rules need Core or higher |
| Owner | A rule runs as whoever saved it last, who must be on the team, be this project's owner or an editor, and be a member of the destination. An owner problem turns the rule off |
| Same team | A move to another team |
| Readers | A move into a project that anyone can read, or join by themselves, who cannot read the source; so never private to public |
| Archived | A move into an archived project |
| Assignee | A rule assigning someone who could not open the project |
| Nested | A sub-task moving without its parent |
| One hop | A rule reacting to a rule |
| Rate | More than 3 applied runs on one task, or 2 on one milestone, within an hour |

## What a move carries

A milestone takes its whole sub-tree (above). A task takes its sub-tasks, comments, notes, chat card and thread
(`task_card_move`). It gets a new display ID; the old one keeps resolving.
Tags are matched by name in the destination; the milestone and sprint are cut.

## What people see

| Who | What |
| --- | --- |
| Task history | `automation_applied` / `automation_refused` rows, shown as "Moved by rule R", "Changed by rule R", "Rule R not applied: reason" |
| New project's chat | The moved card; nothing extra |
| Old project's chat | One line: a rule moved a task or a milestone (moves only; a move by hand posts nothing) |
| Assignee | A notice on the card ("A rule moved your task"), or the ordinary assignment notice when the rule also reassigned. The rule's owner is not told about their own rule |

**History reasons** are coarse on purpose, because everyone who reads the task
reads them: `destination`, `owner`, `plan`, `nested`, `rate_limited`, `error`,
`bad_status`, `assignee_not_allowed`, `too_many_tasks` (milestones). A
milestone's rows carry `milestoneId` in their metadata, so the app can say
"milestone". The exact code is in the rule's run log,
which only a manager of the rule who is on the destination sees.

### The old chat's line and privacy

A rule may move a task into a project **fewer** people can open, and a chat
message is one row that every member reads. So the stored line holds the rule's
name and two ids (`movedTaskId`, `destinationProjectId`; for a milestone,
`movedTaskId` is its backing task and `movedMilestone` is true); never the new
project's name, nor the task's title or display ID. The app resolves them per
viewer: "another project" for someone who has not joined it, "a task" for
someone who cannot open it. The line has no sender (a member cannot forge one),
sends no push or activity, and its stored fallback text (chat list preview,
search, the agent, webhooks) is English.

## API

Under `/api/v2/projects/<project_id>/automation-rules/`: list and create,
`<rule_id>/` (read, change, delete), `order/`, `dry-run/` (what the project's
current tasks would do; writes nothing; Core and up) and `<rule_id>/runs/` (the
last 50 runs). Only the project owner or an editor.

## Data

`AutomationRule` goes with its project; `AutomationRun` goes with its task (a milestone's, with its backing task).
Finished runs older than 90 days are in the `automation_runs` set of
`prune_housekeeping`, which deletes only with `--apply` and is not scheduled
yet. See [`DATA_MAP.md`](DATA_MAP.md).
