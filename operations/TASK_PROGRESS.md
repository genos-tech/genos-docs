# Task progress — `last_progress_at` and `TaskProgressFact`

**Status:** MIP-1351. genos-api #692 (data layer), #693 (readers and the stale-task
rule), #694 (the progress endpoint), genos-frontend #835 (column, sort, milestone card) and
#836 (the "Under it" view). Built from Ken's three
decisions on the task, written down in §2.

"Is this milestone moving?" used to need every child task's history collected by
hand. Now every task and milestone carries **`last_progress_at`**: when it, or
anything under it, last had real progress. A new fact table keeps the history
behind that value: which task changed, when, by whom, how far below.

## 1. What is stored

| What | Where | Meaning |
| --- | --- | --- |
| `TaskMaster.last_progress_at` | nullable `DateTimeField` | The later of the task's own last real change and the last change to any descendant. A milestone's value is on its **backing task** (a milestone is two rows, a `MilestoneMaster` and a backing `TaskMaster`), so milestones and tasks share one column. `NULL` = nothing recorded yet. |
| `TaskProgressFact` | table `origin_taskprogressfact` | One row per (task or ancestor, change). `ancestor_task` is the row the fact is about, `source_task` the task that changed, `depth` how far below (0 = its own change, 1 = a direct child, 2 = a grandchild...), plus the `activity`, `actor`, `action_type` and `ts`. |

The hierarchy is the `parent_task_id` chain. A task in a milestone hangs under the
milestone's backing task, so **one walk upward covers task → parent task → milestone**.

`ts_updated_at` is never touched by any of this. Syncing (`getProjectTasks?since=`),
`get_stale_tasks` and the "Last Updated" column keep meaning what they meant.

## 2. The rules

1. **What counts.** Anything a person or an integration does to a task: status and
   field edits, comments, attachments, PR links and PR comments, creating, deleting.
   It counts for the task itself **and every ancestor above it**.
2. **What does not.** A change carried along by a bulk operation
   (`metadata.cascade`: a milestone move, a sprint push, a tree repair), so that
   moving a milestone does not look like progress on each of its 50 tasks; and a
   status flip derived from dependency edges (`derivedFromDependencies`), because
   nobody did anything. Both still move `ts_updated_at`, which is for sync.
3. **A task's own edits count.** `last_progress_at` equals "its last real change"
   for a task with no children. It differs from `ts_updated_at` only when a child
   changes (the parent's value moves, its `ts_updated_at` does not) and for the
   cases in rule 2 (the other way round).
4. **History stays with the parents the task had at the time.** A task that moves
   to another parent leaves its past with the old one. The move itself is recorded
   for the **new** parent. Facts are written once and never edited.
5. A new task starts at its creation time. A task nothing has happened to since the
   backfill has `NULL`, and readers show "-" / nothing.

## 3. How it is written

Every audit row goes through `_record` in `origin/signals/task_signals.py`. It
offers each one to `origin/services/task_progress.py`, which

1. inserts the facts (inside a savepoint, so a failure cannot poison the caller's
   transaction), and
2. queues the affected tasks and asks the change feed to bump.

The value is then **recomputed from the committed facts as the first step of
`change_feed.flush`** (`task_progress.drain()`), with a queryset `.update()`:

- *After commit, not inside it.* An edit under a busy milestone would otherwise hold
  the milestone's row lock until it commits, and two transactions touching the same
  siblings in opposite order could deadlock on it.
- *Recomputed, not carried.* An earlier version carried the timestamp in the queue.
  A rolled-back transaction left its time behind and the next unrelated commit
  applied it, moving a task for a change that never happened. A stranded id now
  recomputes to the value it already had.
- *Inside the feed's flush.* A client that sees the new feed version must read the
  new value, and the flush also clears the cached project-tasks response, which must
  not be rebuilt from the old one.

A failure anywhere here is logged and never fails the write being audited. A
dangling `parent_task_id` (pointing at a deleted row) ends the walk: a fact for a
missing task would fail the foreign key at COMMIT, past any savepoint.

## 4. Where it is read

| Surface | What |
| --- | --- |
| REST | `lastProgressAt` on every task payload (project list, team list, my assigned, one task, by thread) and the milestone payload. Same `str(datetime)` form as `updatedAt`; `null` until recorded. |
| `getProjectTasks?since=` | The delta also matches `last_progress_at`, so a browser is sent a parent or milestone whose **child** changed although its own `ts_updated_at` did not. |
| MCP | `last_progress_at` on `get_task`, `list_tasks`, `list_milestones` and `get_milestone_summary`; `get_stale_tasks` (below); and `get_progress_history`. |
| Table | A **Last Progress** column (an age, "3 days ago"; the exact time on hover; "-" when none) and a sort choice of the same name. Visible by default. |
| Milestone card | "Last progress 3 days ago" under the progress bar. |
| Favorites | The task sidebar's Favorites list is ordered by each milestone's `last_progress_at`, most recent first (MIP-1352): the server orders `GET /api/v2/milestone/favorite/list/` that way (nulls last, then most recently opened) and sends `lastProgressAt` on each favorite; the client re-sorts by the live milestone's value when it is newer. Opening a milestone no longer lifts it. Each row also shows its project's image. |
| Progress endpoint | `GET /api/v2/task/progress/?task_id=&min_depth=&since=&limit=&cursor=` (MIP-1365): what changed at or under a task or milestone, newest first. Each entry is the activity row exactly as `GET /api/v2/task/activity/` serialises it, plus `factId`, `depth` and `sourceTask` (`id`, `displayId`, `title`, `isMilestone`, `isDeleted`); `nextCursor` is an opaque (time, id) pair, and a made-up one is the first page. Project membership is required, and a missing, deleted or unreadable task is the same 404. A change to a task the caller cannot open (it has since moved to a project they are not on) is left out whole, filtered in the query so pages stay full; a deleted task they could otherwise open stays (MIP-2550). |
| Activity tab | A task or milestone that has sub-tasks gets **Own changes / Under it** at the top of its Activity tab (MIP-1366). "Under it" lists the changes below it, each headed by the task it happened to (a link, or just the name for a deleted one), drawn by the same feed as the task's own history, with Load more. It reads again whenever the item's `lastProgressAt` moves, so a sub-task change shows up without reopening. |

`get_progress_history(task_id, since?, limit?)` is **MCP-only**: what changed at or
under a task or milestone, newest first (which task, `depth`, kind of change, who,
when, `via`). It needs **project membership**, which is stricter than `get_task`: an
assignee who is not a member can read their task but not what happened to its
siblings. As on the endpoint, a change to a task the caller cannot open is left out, title and id
included (MIP-2550). Bulk moves and derived flips are not listed because they are not facts.

**`get_stale_tasks`** counts progress under a task as activity: a task is stale only
when *both* its own `ts_updated_at` and its `last_progress_at` are older than the
cutoff, `days_stale` and the ordering use the later of the two, and the filter runs
before the limit, so busy parents no longer crowd out a task that is really stuck. A
task with no progress recorded is judged by its own edits, as before.

**The in-app agent.** The MCP fields are added with `McpTool.augment`, after the
registry tool and its access check, and `get_progress_history` lives in
`origin/views/public/mcp/progress/`, registered MCP-only. Nothing under
`origin/search_engine/` changed for them, so the in-app model sees none of it. The
one exception is `get_stale_tasks`, a registry tool the in-app agent shares: its
query changed on purpose (Ken's decision on #693), so the agent-evals job runs for
that PR.

## 5. Deploying it: the backfill

The live writer only sees changes made after it ships. Existing tasks have
`last_progress_at = NULL` and no facts until the backfill runs. See
[`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.23 for the commands.

`backfill_task_progress` rebuilds both from `TaskActivity`, applying the same rules
as the writer (cascade rows and derived flips are skipped). It is idempotent (a fact
is unique per activity and ancestor), only ever **raises** `last_progress_at`, gives
a task with no history its creation time, and does not touch `ts_updated_at`.

**It uses today's tree.** A task's past parents are not stored anywhere, so an old
change is attributed to the ancestors the task has now. History from before the
writer shipped is therefore approximate wherever a task has been moved. Everything
written after is exact.

## 6. Cost

- About one fact per ancestor level per audit row, plus the task's own: usually 1-3
  extra rows per change, so the table ends up roughly 2-3x `TaskActivity`.
- One small SELECT per ancestor level to find the chain.
- One extra feed bump per audit row outside a transaction (inside one, the feed's
  flush already coalesces them).

## 7. Known limits

- `get_progress_history` has no cursor: `since` and `limit` page it by time.
- The "Under it" view is offered only for an item that has sub-tasks in the loaded
  project list: for a leaf task it would only repeat the task's own history.
- A progress entry is the activity row of the CHILD, so a restore of a replaced
  description is not offered from the parent's feed: open the sub-task for that.
