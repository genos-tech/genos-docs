# ACL endpoint audit

**Run 2026-08-02.** Every list/enumeration endpoint in `genos-api`, plus the
single-object GETs that take an id, checked against source.

This is the audit `PRODUCT_READINESS_PLAN.md` §4.1 calls for — _"The hard part
isn't the role — it's auditing every list endpoint so a guest can't enumerate
the whole team. That's a security review, not a feature toggle."_ It was run
before building guest collaborators, and it found that **the ACL model does not
hold for full members either**. Those defects are live and predate the guest
work; remediation therefore ships first, on its own cadence.

## How to read a row, and why that matters

| Mark    | Meaning                                                                                                         |
| ------- | --------------------------------------------------------------------------------------------------------------- |
| **[V]** | I opened the file and read the handler. Treat as fact.                                                          |
| [R]     | Reported by an automated pass and survived an adversarial refutation agent. **Treat as a lead, not a finding.** |
| ✅      | Fixed; PR named.                                                                                                |
| ❌      | Checked by hand and found NOT to be a defect.                                                                   |

**The [R] rows contain false positives.** Of the severe rows sampled by hand,
`UserProfileView.put` was reported `high`/unscoped and was not unscoped —
it checks `str(request_user_id) != str(user_id)` and returns 403
(`user_views.py:37`). Four of five sampled confirmed; one did not. (It did
have a real hole, a different one: it let you write your own `email` and
`is_staff`, and the like. api #395 fixed that; see its row.)

So: **re-read the handler before writing a fix for any [R] row.** This is the
same discipline `PRODUCT_READINESS_PLAN.md` §4.2 records the hard way — that
doc was confidently wrong four times, every time by reading models or memory
instead of grepping the views. An audit table is exactly the kind of artifact
that launders a guess into a fact.

## Status (2026-08-02)

**All 208 rows are now closed or refuted.**

| Tier           | State                                                                                        |
| -------------- | -------------------------------------------------------------------------------------------- |
| critical (14)  | ✅ closed — api #252/#254/#255/#256, sockets #14, collab #8                                  |
| high (39)      | ✅ closed — 13 fell out of the critical series, 6 refuted by hand, 20 fixed in api #265–#268 |
| medium (19)    | ✅ closed — api #259/#265/#269/#270/#271/#272/#273                                           |
| low / ok (135) | correctly scoped                                                                             |

> **Superseded as a completeness claim — see [2026-10-18](#2026-10-18-what-this-audit-missed).**
> "All 208 rows closed" was true of the rows. It was not true of the API: a
> later code audit found routes this one never listed, open to any signed-in
> user in any tenant. Those are closed now, and the question this table
> could not answer — _is there a route nobody checked?_ — is asked by CI.

### The last row was misfiled in this document, by its author

`GithubWebhookView.post` was carried here — in a published revision of this
file — as _"an inbound webhook with no authenticated user… a stored-content
question, not a membership one, so it is deliberately not bundled."_ That
sentence was written from the audit summary. **The handler had not been
read.**

Reading it (api #273) found the opposite. `_close_tasks_for_merged_pr` and
the two `_record_*` helpers each scanned `TaskMaster` across the **whole
install**, matching a task's display id (`project.code` + number) against the
PR's head branch name. Project codes are short, guessable strings, so a
branch named after another customer's task **closed that customer's task**.
And the trigger is not a Genos account: one shared `GITHUB_WEBHOOK_SECRET`
signed every registered repo's payloads, so push access to any connected repo
produced a valid signature. (Since MIP-618 each repo's hook has its own
secret, and a delivery may only act on a PR in the repo it was signed for;
hooks from before keep the shared one until re-keyed. The tenant scope from
api #273 stays: a repo's own secret says nothing about which tenant its
branch names may reach.)

A cross-tenant write by an unauthenticated actor is **critical-tier by this
document's own definition** — filed two tiers below it, and then given a
deferral rationale that read as considered judgement.

This is the third time this file has recorded the same lesson, so it is worth
stating without hedging: **a summary is not a finding, a severity is not a
finding, and a deferral rationale is not a finding.** All three have to come
from the handler. The deferral is the dangerous one, because unlike a wrong
fix it produces nothing for a reviewer to notice.

### The re-read was worth doing

**Six of the 39 `high` rows were not defects at all.** Each was reported
`unscoped` or `idor` and each already had the check it was said to lack:

| Row                                           | What it actually does                                       |
| --------------------------------------------- | ----------------------------------------------------------- |
| `UserProfileView.put`                         | checks `str(request_user_id) != str(user_id)` → 403         |
| `AllFavoriteNotesMetaView.get`                | calls `validate_request_user`                               |
| `AllRecentNotesMetaView.get`                  | calls `validate_request_user`                               |
| `search_kb`                                   | inherits a `ctx.team_id` that api #260 made server-verified |
| `MilestoneView.post` · `SprintConfigView.get` | already closed by the critical series                       |

That is roughly one in six — close to the one-in-five this document
estimated from a five-row sample. **Fixing the list without reading the
handlers would have produced six pointless changes to correct code**,
each carrying its own risk of breaking something real.

Not being IDOR didn't make `UserProfileView.put` safe, though. It let you
write your own `email` (with no re-verification), `is_staff` and
`groups`. That was a different hole, which api #395 (MIP-742) closed with
a field allow-list.

### And the reads corrected the fixes twice

Twice the existing test suite encoded a behaviour a naive fix would have
removed, which is the other half of why "re-read first" is not ceremony:

- **Orphaned tasks.** `ProjectMaster` deletion is `SET_NULL`, so a task
  can legitimately belong to no project. A plain `project_id__in` filter
  made those vanish from the team list; `test_get_team_tasks_handles_null_fks`
  caught it (api #266).
- **The GitHub PR endpoint.** Returning `{"pulls": []}` for an
  inaccessible task looked harmless, but `test_404_when_task_unknown`
  pins 404 for an unknown id — so the two would have become
  distinguishable, an existence oracle (api #268).

## 2026-10-18: what this audit missed

A second, code-first audit (the MIP-617 pre-launch security pass) found
routes where **any signed-in user, in any tenant, could read or change
another tenant's data by id** — after every row above was closed. They were
fixed as MIP-711's sub-tasks, each with a cross-tenant test that fails
before its fix:

| Status                                    | Where                                                                                                    | What was open                                                                                                                                                                                  |
| ----------------------------------------- | -------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ✅ api #384                               | `task_views.py` — attachments, body attachment, comments, reactions, mentions, dependencies, task create | No `can_access_task` at all. Upload/list/delete any task's files; comment or react **as any `sender_id`**; edit or delete anyone's comment; link any two tasks; create a task in any project.  |
| ✅ api #385                               | `favorite_note_views.py` · `recent_note_views.py`                                                        | Favorite/recent any `note_id`, then read its title back from the sidebar — every personal, task and chat note on the install, ids being sequential.                                            |
| ✅ collab #14                             | Hocuspocus `onAuthenticate` · `connection.readOnly`                                                      | A note viewer's edits were accepted and broadcast; revoking access left open editors connected (now re-checked periodically).                                                                  |
| ✅ api #386 · sockets #26 · frontend #507 | task comment / reaction / heartbeat / `typing` / `presence.ping`                                         | Broadcast rooms, comment authors and presence cards taken from the client: post into another project's room, impersonate a colleague's roster row, ship phone/email across a cross-team share. |
| ✅ api #391                               | `CheckProjectExistsView` · `ProjectMasterView.delete`                                                    | Existence oracles: "does team X have a project named Y" for any team; an owner-only refusal (200) for a real project id vs 404 for a made-up one.                                              |

**Two of these were rows here, marked ❌ not a defect.** The "re-read was
worth doing" table above refutes `AllFavoriteNotesMetaView.get` and
`AllRecentNotesMetaView.get` because they _call `validate_request_user`_.
They did — and it proves only that the caller asked for **their own list**.
What was on the list was never checked: the ids went straight into
`note_id__in`. The refutation read the guard that was there and didn't ask
what it guarded. The lesson in this file is "read the handler"; the
refinement is **read it for the id that crosses the boundary, not for the
presence of a check.**

The rest were never rows. The audit's passes were scoped to list and
enumeration endpoints plus single-object GETs, so writes on task
sub-resources, the collab and socket servers, and yes/no endpoints fell
outside what it was asked to find.

### The replacement: every route declares its check, in CI

A table can't show the route nobody listed, so the completeness question now
lives in `genos-api` itself (api #391):

- `origin/tests/route_access.py` holds one entry per routed DRF view — 242
  classes — as one of `public(reason)`, `signed_in(reason)`,
  `self_only(reason)` or `checked(*helpers)`.
- `origin/tests/test_route_access.py` walks the URL resolver and fails on a
  routed view with no entry (naming it), a stale entry, a `public` entry
  that isn't actually anonymous (or the reverse), a named helper none of the
  view's handlers can reach, a handler of a `checked` view that reaches none
  of its helpers and never refers to the caller, or a `self_only` view that
  never mentions `request.user`.

It cannot prove a reachable helper is applied to the **right id** — that is
exactly the `validate_request_user` mistake above, and it stays the job of
each endpoint's cross-tenant test. What it guarantees is that a new route
can't ship without someone writing down, in the PR, what stops a stranger.

The same PR found a fail-closed bug the other way round: the two v3
surface-activity endpoints checked a bare `TeamMembers` row, which refused a
team **owner** without one in their own team. Use `is_team_member`, which
counts ownership. It also deleted `GetAllTeamsView` (every team's name and
email, to any caller) and `NotePermissionView`: unrouted and unreferenced,
and one `path()` away from live.

## 2026-11-14: the sidebar Activity feed follows access (MIP-1513, MIP-1560, MIP-1566)

`GET /api/v3/activities/` is the member's own feed (always `recipient = request.user`), but a row
was kept and served with its content after the member **lost** what it was about: it embedded the
message (body, sender, attachments) of a chat the member had left or been removed from, and the
`meta` (title, first line, display id, project id) of a task or note they could no longer open. The
feed now judges every row against the access rule of the thing it is about, and tells the client
which rows to forget.

| Row | Judged by | Gone when |
| --- | --- | --- |
| Chat rows (`channel` set) | the chat-membership rule `chat_member_q` on a live chat (what `can_read_chat` applies; a project chat is the project's people, a stray channel-member row opens nothing) | the member left or was removed, the chat was deleted (api #846) |
| Task body (surface 5) | `can_access_task` in batch form: project member or owner, assignee, reporter; **and the task is not soft-deleted** | the member is off the project, or the task is gone or soft-deleted (api #850, #855) |
| Personal, task and chat notes (surfaces 6, 7, 8) | `get_effective_role` in batch form (`readable_note_ids`); a personal note's owner reads it | the grant was revoked, the chat was left or deleted, a team folder was made private, the note is gone (api #850) |
| AI-app notice (surface 10) and other surfaces | never judged | - |

A row naming no task or note id (or a non-numeric one) gets no benefit of the doubt: it is dropped.
A soft-deleted task is unreadable **for the feed only**: `can_access_task` itself is unchanged, since
about 50 callers use it and some already add their own `is_deleted` check; a restored task gets its
rows back (api #855).

**Tombstones.** A row that is simply left out would break incremental sync (the client stores
`server_time` as its next `since` and never re-fetches an older row), so the first page of a sync
(no `cursor`) also carries a top-level `tombstones`: the ids, and only the ids, of the caller's own
rows they can no longer read, within the 30-day retention window (or back to `since` if older),
newest first, at most 2,000, merged across chat and surface rows. A `cursor` page carries `[]`; so
does an unparseable `team_id`; `?team_id=` narrows it as it narrows `activities`. It is a sibling
key, not `{id, tombstone: true}` rows inside `activities`, because an old client maps every item
through `v3ActivityToLegacy`, which would throw on a content-less stub and stop syncing for good.
Rows of lost things no longer count toward the 200-row page. The cost is a fixed number of queries
however many rows (one extra statement for the candidate surface rows, then a few per surface type, never
per row), pinned by a test; it has not been measured on production-size data.

The web client (genos-frontend #963, MIP-1559) reads `tombstones` on the first page only and removes
each id from its local store on an incremental sync; a full reload clears the store anyway, and an older
server without the key behaves as before. `create_task_assign_activity` now uses `can_read_chat`, so a
member of a **deleted** chat no longer gets an assignment row (api #846). Nobody gains access from any
of this: the cost is only that a person who lost a chat or task stops seeing it in their feed.

## 2026-11-15: a task of a soft-deleted project is not reachable (MIP-1621)

`ProjectMaster.is_deleted` marks a project that is gone. The app's own delete removes the row
(`services/project_delete.py`; nothing sets or clears the flag any more), so a project with the flag set is
legacy data, and a production count on 2026-11-15 found none and no task in one. The hole was still real: the
shared guards never looked at the project, so a member, an assignee or a reporter kept listing, searching,
reading and editing such a task. A task of a soft-deleted project now reads exactly like a task that is not
there (same status, body, tool text and rows written, so no id is an existence oracle). It was shipped as two PRs:
the app half (always on) and the agent and MCP half (behind `AGENT_PARITY_FOLLOWUPS`, on by default).

**The app (always on; api #917).** One helper, `services/live_projects.py`, says which tasks are in a live
project (`not_in_gone_project`, a `Q` that keeps a task with no project), and the guards use it.

| Surface | Before | Now |
| --- | --- | --- |
| `can_access_task` (about 50 call sites: task, comments, attachments, dependencies, activity, deliveries, GitHub, media, notes, undo) | the project was never asked; `include_deleted=True` is about the task, not the project | refuses a task of a soft-deleted project like a missing one (one more `WHERE` on the query it made; `include_gone_project=True` exists only for the one flagged agent caller) |
| Task save, create | save answered a refused id differently from a missing one; create filed a task into the project | save looks the row up with the project filter (the body of a missing id); create answers "Project not found." |
| Team-wide lists (`getTeamTasks`, `getTeamTasksPage`, `task/meta`, `getMyAssignedTasks`, `search/teamTasks`, `search/taskByDisplayId`, the public API `GET /tasks/`) | scope came from `ProjectMembers` rows, which have no `is_deleted` | `reachable_project_ids` and `member_project_ids(live_only=True)` leave a soft-deleted project out in the same query, shared projects included |
| Project-scoped reads (`getProjectTasks`, `childTasks`, `search/teamTasks` with a project, `task/progress`, `task/recent/open`, the milestone detail, edit, delete, assignees and conversion) | answered 200 with the rows | `is_project_member(..., live_only=True)` or a project filter on the lookup: the "Project not found." / "Milestone not found." of a missing one |
| Dependency lists, Activity feed task rows, mention cards | the SQL and batch twins of `can_access_task` did not look at the project | `_openable_task_q` and `task_reader_pairs` follow the guard (tests pin the twins equal) |
| App search and the Spotlight typeahead (`POST /api/v2/search/`) | hits of the project's tasks, comments and notes | a `must_not terms project_id` clause in the OpenSearch filter, built only when a project is gone (the filter of every other search is unchanged), also for the graph expansion; counts and pages are the live set |

**The agent and MCP (flag `AGENT_PARITY_FOLLOWUPS`; api #918).** `agent/tools/project_gone.py` holds the three
pieces: `task_is_gone(task)` (a by-id load answers "Task N not found." for a deleted task or one of a soft-deleted
project, after the team check and before the ACL check, so no "Not authorized" and no "has been deleted"),
`live_tasks_q(prefix)` (a `Q` for the list queries, `Q()` with the flag off) and the older `in_deleted_project`.
Fixed: `list_tasks` (the assignee and reporter branches of its ACL reached the project; the parent filter too),
`list_task_dependencies`, `get_milestone_summary`, `get_sprint_summary`, `find_task_by_delivery`,
`get_progress_history`, the by-id writes (`add_comment`, `assign_task`, `update_task`, `update_tasks_bulk`,
`update_task_dependencies`, `add_task_delivery`, `remove_task_delivery`, `update_comment`, `delete_comment`,
`restore_task_body`, `create_todo_item` through `task_access.load_task`), a gone task as a parent (`create_task`,
`create_task_plan`, `update_task`), `manage_milestone`'s "converted to" hint, MCP display ids (`resolve_task_ref`),
and everything behind `LabelAccess` and `item_lines.readable_task_q` (the briefing, the timeline, item lines, unread
digest, importance marks, approval-card labels), the timeline's thread claims, report context and links, citation
chips, entity chips and links. A project-less task is live everywhere.

**Left on purpose, and why.** Task notes (`note_role`: `get_effective_role`, `readable_note_ids`, favourites, recents),
PM chat messages that carry a task card (`chat_member_q`), calendar sync and webhook writes on such a task, the
email outbox and stored inbox rows (a stored snapshot of free text: there is no task or project id to filter on),
`list_today_todos` links, the project list itself (it names a project, not a task), and the index chunks (hidden at
query time, not purged). The agent's `search_knowledge_base` keeps its post-filter (a page can come back short).
Nothing here restores a soft-deleted project, and no data was changed.

## 2026-11-14: task collaborators must be able to open the task (MIP-1567)

**Status:** genos-api #861 and genos-frontend #972, both open when this was written; merge the
frontend PR first. A collaborator was never a reader: `can_access_task` lets in a project member or
owner, the assignee and the reporter, and a collaborator who is none of those (a teammate who is only
on the team) could not open the task. Yet every path that **added** collaborators accepted "a member of
the project or of its team", and the two fan-outs that notify collaborators (a task comment, a task-body
comment) did not re-check, so such a person was listed and told about a task they could not open.
`can_access_task` and `task_acl_user_ids` are untouched (Ken's decision: a collaborator is not a reader).

- **One write rule, `may_collaborate`** (`services/task_collaborators.py`): a member or owner of the
  project, or one of the task's assignee or reporter. It applies to the task `POST` (a person who fails is
  silently dropped, as before), the task `PUT`, milestone create and `PATCH` (both **refused with 400**, naming
  why: "is not a member of this project, so they could not open the task. Add them to the project first"), the
  MCP and in-app `create_task` and `update_task`, and the milestone-to-task conversion. `may_name_person`
  ("team or project") is **not** tightened: assignee, reporter, milestone assignees and member custom fields keep it.
- **A send-time filter**: `notifiable_collaborator_ids` keeps the collaborators that `task_reader_ids` (the batch
  form of `can_access_task`, two queries however many people) says may open the task. Both fan-outs use it.
- **A leave hook**: removing someone from a project (every path, including the team-departure cascade) takes them
  off the collaborators of that project's tasks, unless they are the assignee or reporter or still a member;
  rejoining does not restore them.
- **The picker** (`MultiMemberPicker`, all three mounts: task preview, milestone preview, create form) offers only
  the project's members, the owner, and the assignee and reporter the form holds, from
  `GET /project/members/?project_id=` fetched when the list opens; while the roster is unknown it shows only the
  assignee and reporter, and a failed request stays on that (fail closed). Collaborators already saved who would not
  be admitted now stay visible as chips and removable, and cannot be added back. A save the server still refuses
  (a stale roster) drops only the refused person and sends the rest, instead of throwing the edit away.
- **Existing data is not rewritten.** An outside collaborator already on a task stays listed (and shows in
  `get_task`) but is no longer notified; a dry-run-first cleanup needs Ken's go. Not changed: prior commenters who left
  the project still get the comment fan-out; a task moved to another project keeps collaborators who are not on the
  destination (silent, not pruned). The in-app tool declaration still says "on the team or project" (changing it moves
  the model-visible goldens, so it waits for the grouped batch); the MCP-only descriptions say "a member of the project".
- The activity feed (above) already hid such a task's rows from an outside collaborator.

## 2026-11-15: task attachment delete and comment reactions (MIP-1582)

**Status:** genos-api #878. Found while building the agent
parity tools (MIP-1562, MIP-1563): those tools guarded these cases on their own path and the REST routes
were left as they were. Nothing here was exploited (production has one user); it is correctness
hardening, and nobody gains access.

**Who may delete a task file: anyone who can open the task.** A project member or owner, the task's
assignee, its reporter (`can_access_task`), whoever uploaded the file. This is the intended rule, not an
oversight: `TaskAttachments` has no uploader column, so "only the uploader" cannot be enforced; the task's
history row `attachment_added` names who added it. The agent's `delete_task_attachment` follows the same
rule, through the same service (`services/task_attachment_manage`). A deleted (soft-deleted) task is
refused like a missing one, on the page and in the tool: its media is already unreadable, and its files
stay as they are. Narrowing the rule (uploader or project owner) is a product decision that needs the
column first.

`DELETE /api/v2/task/attachment/`:

- **Order.** The row goes first, in one transaction, and the file leaves storage only after that has
  committed. A rollback keeps both; a storage failure leaves an orphan file that nothing lists (logged with
  the attachment id and the error type, never the path), instead of a listed file that is gone.
- **Teammates' caches.** The task's `updated_at` is stamped and the change feed told, so a browser that
  syncs "tasks changed since my checkpoint" drops the file. (Adding a file still does neither; follow-up.)
- **A 204 has no body.**
- **Ids are never reused.** The next id is one more than any number the task has ever had, read from the
  larger of its live files and its history (`attachment_added` / `attachment_removed` carry the number). A
  stale tab, or an agent approval that waited, can no longer delete a replacement that took the same
  number. A task whose history is gone (a retention period, or files older than the history) falls back to
  the live rows, the old rule.

`POST|DELETE /api/v2/task/comment/reaction/`:

- **One reaction per person, emoji and comment.** A repeat POST answers 200 with the row already there
  (201 for a new one) and tells nobody again. A DELETE removes every copy of the caller's reaction.
  Rows that doubled up before the fix are cleaned by `manage.py dedupe_task_comment_reactions` (dry run by
  default, `--apply` removes later copies, counts only). A database unique constraint is possible after
  that and is its own task (a migration).
- **The comment must exist.** A missing, deleted or another task's comment is "Comment not found." (404).
- **The emoji follows the agent's rule** (`task_comment_reactions.check_emoji`): a Unicode emoji or the
  team's `:name:`, at most 64 characters, no text, spaces or control characters. Removal matches the stored
  string as it is, so a reaction written before the rule stays removable.
- **The team is the task's.** `team_id` in the body (or the query) is accepted and not read.

## Scale

**208 endpoints audited. 207 findings stand, 1 refuted by the adversarial pass.**

| Severity | Count | Meaning                                                                     |
| -------- | ----- | --------------------------------------------------------------------------- |
| critical | 14    | cross-tenant data, or a membership/data mutation, by any authenticated user |
| high     | 39    | another user's data, or team-wide PII, with no membership check             |
| medium   | 19    | filed as "team-wide data to a verified team member" — 4 of them were live   |
| low / ok | 135   | correctly scoped, or negligible                                             |

By verdict: `unscoped` 53 · `idor` 23 · `ok` 128 · `unrouted` 2 · `guest-blocker` 1.

Two structural causes account for nearly all of it, and both are stated in
`origin/views/utils/scope_guards.py`:

1. **There is no permission layer.** No `BasePermission` subclass existed
   anywhere; `DEFAULT_PERMISSION_CLASSES` is unset, so DRF's fallback is
   `AllowAny`; every authorization decision is inline in a view body.
2. **`resolve_team_role` / `resolve_project_role` return `VIEWER` for a total
   non-member.** A guard written as "resolve the role, then compare"
   therefore admits strangers. They answer _what may this member do_, never
   _is this a member_.

There is also no team middleware and no `teamId` header: `team_id` is a
client-supplied parameter on every endpoint, trusted by default.

---

## Critical (14)

| Status      | Endpoint                                     | Route                                                         | Location                                       | What it exposes                                                                                                                                            |
| ----------- | -------------------------------------------- | ------------------------------------------------------------- | ---------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ✅ api #252 | `TeamMembersView.post`                       | `/api/v2/team/join/`                                          | `origin/views/common/team_views.py:297`        | Echoes {team, attendee} 201. Its real effect is a write: it creates (or un-soft-deletes) a TeamMembers row, i.e. it grants team membership.                |
| ✅ api #256 | `MilestoneView.get`                          | `GET /api/v2/milestone/<int:milestone_id>/`                   | `origin/views/task/milestone_views.py:215`     | One milestone in full: title, description body, status/priority/effort, dates, tags, links, customFieldValues, chat/thread linkage, plus reporter + assi…  |
| ✅ api #256 | `MilestoneView.patch`                        | `PATCH /api/v2/milestone/<int:milestone_id>/`                 | `origin/views/task/milestone_views.py:329`     | The updated milestone via \_serialize_milestone (enumerates reporter/assignees/collaborators with email), plus newly_mentioned_user_ids / all_mentioned_u… |
| ✅ api #256 | `MilestoneView.delete`                       | `DELETE /api/v2/milestone/<int:milestone_id>/`                | `origin/views/task/milestone_views.py:481`     | Only a message, but it is destructive: soft-deletes the milestone, soft-deletes its backing TaskMaster row (status="Deleted"), detaches every child task…  |
| ✅ api #256 | `MilestoneAssigneesView.post`                | `POST /api/v2/milestone/<int:milestone_id>/assignees/`        | `origin/views/task/milestone_views.py:521`     | The whole milestone via \_serialize_milestone, which means the response echoes the just-added user's email, first/last name, username and avatar (milesto… |
| ✅ api #256 | `MilestoneAssigneesView.delete`              | `DELETE /api/v2/milestone/<int:milestone_id>/assignees/<uu…`  | `origin/views/task/milestone_views.py:557`     | The whole milestone via \_serialize_milestone (reporter/assignees/collaborators with email). Side effect: removes the MilestoneAssignees row and re-syncs… |
| ✅ api #255 | `GetSearchTeamTasksView.get`                 | `GET /api/v2/search/teamTasks/?team_id=&project_id=&status…`  | `origin/views/task/search_views.py:24`         | A task list: projectId, projectName, projectCode, projectTags, taskId, displayId, title, isMilestone, status, tsUpdated. Task titles and project names a…  |
| ✅ api #256 | `SprintConfigView.post`                      | `POST /api/v2/sprint/config/`                                 | `origin/views/task/sprint_views.py:269`        | The upserted config (projectId, teamId, cadence). Side effect: rewrites another tenant's sprint cadence and materializes Sprint rows via \_ensure_upcomin… |
| ✅ api #256 | `ProjectSprintsView.get`                     | `GET /api/v2/sprint/list/?project_id=`                        | `origin/views/task/sprint_views.py:324`        | Every sprint for the project — sprintId, projectId, teamId (sprint_views.py:223), name, sequence, start/end dates, derived status. No PII, but sprint na…  |
| ✅ api #256 | `SprintView.post`                            | `POST /api/v2/sprint/`                                        | `origin/views/task/sprint_views.py:367`        | The created sprint (ids, name, dates, status). Side effect: inserts a Sprint row into the caller-supplied project and stamps it with that project's team.  |
| ✅ api #256 | `SprintView.patch`                           | `PATCH /api/v2/sprint/<int:sprint_id>/`                       | `origin/views/task/sprint_views.py:424`        | The updated sprint. Side effect: renames / re-windows / re-statuses any tenant's sprint.                                                                   |
| ✅ api #256 | `SprintView.delete`                          | `DELETE /api/v2/sprint/<int:sprint_id>/`                      | `origin/views/task/sprint_views.py:472`        | A message only, but destructive: soft-deletes the sprint and detaches every milestone pointing at it.                                                      |
| ✅ api #255 | `TaskActivityListView.get`                   | `GET /api/v2/task/activity/?team_id=&task_id=&limit=&offset=` | `origin/views/task/task_activity_views.py:152` | Up to 500 audit rows per call: actionType, fieldName, oldValue, newValue, metadata, timestamp, and actor {userId, userName, avatarImgPath}. No email (\_s… |
| ✅ api #255 | `TaskMasterView.put / TaskMasterView.delete` | `/api/v2/task/`                                               | `origin/views/task/task_views.py:431`          | MUTATION, not a read — included because it is the most severe authorization gap in this file and would be misleading to omit from a scoping audit. PUT e…  |

## High (39)

| Status          | Endpoint                                                          | Route                                           | Location                                                  | What it exposes                                                                                                                                             |
| --------------- | ----------------------------------------------------------------- | ----------------------------------------------- | --------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ✅ api #260     | `get_team_members (_run)`                                         | `POST /api/v2/agent/ask/`                       | `origin/search_engine/agent/tools/get_team_members.py:25` | Full roster of the team: user_id, username, EMAIL, and role for every non-deleted, non-system member. PII (email) for every member.                         |
| ❌ not a defect | `search_kb (_run) — search_knowledge_base`                        | `POST /api/v2/agent/ask/`                       | `origin/search_engine/agent/tools/search_kb.py:25`        | Entity matches with title, snippet and chunk bodies across chat/task/note/project, plus the ids the agent then feeds to fetch\_\* tools.                    |
| ✅ api #260     | `AgentAskView.post`                                               | `POST /api/v2/agent/ask/`                       | `origin/search_engine/agent_views.py:865`                 | NDJSON agent stream; indirectly returns whatever the ~44 read tools return (tasks, notes, chat messages, projects, milestones, sprints, rosters incl. em…   |
| ✅ api #260     | `SearchView.post`                                                 | `POST /api/v2/search/`                          | `origin/search_engine/views.py:32`                        | Ranked chunks across chat / task / note / project entities: titles, snippets and full chunk bodies.                                                         |
| ✅ api #268     | `GithubPullsForTaskView.get`                                      | `/api/v2/github/pulls/for-task/?task_id=`       | `origin/views/common/github_views.py:1057`                | {"pulls": [ {owner, repo, branch, number, html_url, title, state, draft, merged_at} ]} — GitHub PR metadata (incl. PR titles) resolved from an arbitrary…   |
| ✅ api #254     | `InboxItemView.get`                                               | `/api/v2/inbox/`                                | `origin/views/common/inbox_views.py:109`                  | Every inbox row addressed to the named receiver: itemId, itemBody (BlockNote JSON), itemType, isRead, requestStatus, isDeleted, tsSent, itemOptionals. T…   |
| ✅ api #268     | `InboxItemView.put`                                               | `/api/v2/inbox/`                                | `origin/views/common/inbox_views.py:84`                   | `serializer.data` — the whole InboxItems row (team, sender, receiver, item_body, item_optionals, item_type, is_read, request_status, is_deleted). A body…   |
| ✅ api #265     | `MentionGroupView.delete`                                         | `/api/v2/mention-group/`                        | `origin/views/common/mention_group_views.py:139`          | {groupId} only — but it soft-deletes the group, which makes the resolver return an empty member set and silently kills @group fan-out for that team.        |
| ✅ api #265     | `MentionGroupMembersView.post`                                    | `/api/v2/mention-group/members/`                | `origin/views/common/mention_group_views.py:165`          | {groupId, memberUserIds, memberCount} — also enumerates the group's full roster after the write.                                                            |
| ✅ api #265     | `MentionGroupMembersView.delete`                                  | `/api/v2/mention-group/members/`                | `origin/views/common/mention_group_views.py:215`          | {groupId, memberUserIds, memberCount} — the remaining roster, so it enumerates as well as mutates.                                                          |
| ✅ api #265     | `MentionGroupView.post`                                           | `/api/v2/mention-group/`                        | `origin/views/common/mention_group_views.py:35`           | The created group. Side effect: a group row inside whatever `team_id` the body names, attributed to whatever `created_by` the body names.                   |
| ✅ api #265     | `MentionGroupView.get`                                            | `/api/v2/mention-group/`                        | `origin/views/common/mention_group_views.py:63`           | {mentionGroups: [{groupId, groupName, description, memberCount, memberUserIds, createdBy, ts...}]} — every mention group in the named team with its full…   |
| ✅ api #265     | `MentionGroupView.put`                                            | `/api/v2/mention-group/`                        | `origin/views/common/mention_group_views.py:91`           | The updated group via `_serialize_group(group, member_ids)` — including `memberUserIds`, so a rename doubles as a roster read for any group id.             |
| ✅ api #267     | `JoinTeamFromInboxView.post`                                      | `/api/v2/team/join/fromInbox/`                  | `origin/views/common/team_views.py:379`                   | {team, attendee, teamName} 201. Effect is a membership write — creates/revives a TeamMembers row for the _sender of an arbitrary inbox item_ in an \*arbi…  |
| ✅ api #254     | `GetMyTeamsView.get`                                              | `/api/v2/team/getMyTeams/`                      | `origin/views/common/team_views.py:574`                   | Every team the _requested_ user belongs to (teamId/teamName/teamEmail/teamOwnerId/teamImgPath) AND, for each of those teams, the full member list with \*…  |
| ✅ api #254     | `GetTeamMembersView.get`                                          | `/api/v2/team/getTeamMembers/`                  | `origin/views/common/team_views.py:694`                   | Full member roster of the requested team: userId, userName, **userEmail**, avatarImgPath, memberRole, job-title role, baseCountry, customStatus, tsJoine…   |
| ✅ api #254     | `GetTeamMemberInfoView.get`                                       | `/api/v2/team/getTeamMemberInfo/`               | `origin/views/common/team_views.py:787`                   | One person's profile record: teamName, userId, userName, **userEmail**, avatarImgPath, isOfflineForced, job-title role, memberRole, baseCountry, customS…   |
| ✅ api #395     | `UserProfileView.put`                                             | `/api/v2/user/profile/`                         | `origin/views/common/user_views.py:28`                    | The caller's own user row. Cross-user access was already refused; the real hole was field-level (email, is_staff and others were writable), fixed in #395.  |
| ❌ not a defect | `AllFavoriteNotesMetaView.get`                                    | `/api/v2/note/favorite/meta/`                   | `origin/views/note/favorite_note_views.py:21`             | Titles of personal/task/chat notes, plus projectName, taskTitle, displayId, chatId/chatType/threadId and timestamps. No bodies, no email.                   |
| ❌ not a defect | `AllRecentNotesMetaView.get`                                      | `/api/v2/note/recent/meta/`                     | `origin/views/note/recent_note_views.py:91`               | Titles of personal/task/chat notes, plus projectName, taskTitle, chatId/chatType/threadId and timestamps. No bodies, no email.                              |
| ✅ api #268     | `TaskNoteMasterView.get`                                          | `/api/v2/note/task/`                            | `origin/views/note/task_note_views.py:278`                | Full task-note rows including the BlockNote `body` (complete note content), plus title, ownerId, teamId, projectId, taskId, timestamps. No email PII, bu…   |
| ✅ api #267     | `ProjectMasterView.post`                                          | `/api/v2/project/`                              | `origin/views/project/prj_views.py:158`                   | Creates a ProjectMaster row (and, via the `_ensure_pm_channel_for_project` post_save signal, a PM Channel) and returns the serialized project.              |
| ✅ api #267     | `ProjectMasterView.get`                                           | `/api/v2/project/profile/ and /api/v2/project/` | `origin/views/project/prj_views.py:177`                   | Full project profile plus the ENTIRE member roster: per member teamId, teamName, userId, userName, **userEmail** (PII), avatarImgPath, isOfflineForced, …   |
| ✅ api #267     | `ProjectsView.get`                                                | `/api/v2/project/projects/`                     | `origin/views/project/prj_views.py:356`                   | Every project in the supplied team, including `isPrivate=True` projects the caller has never joined: projectId, projectName, projectTags (name/color), p…   |
| ✅ api #267     | `JoinProjectFromInboxView.post`                                   | `/api/v2/project/join/fromInbox/`               | `origin/views/project/prj_views.py:476`                   | Reads an arbitrary InboxItems row by integer id and returns its `item_optionals` contents (project_id, project_name) plus the created membership; side e…   |
| ✅ api #254     | `ProjectMembersView.get`                                          | `/api/v2/project/members/`                      | `origin/views/project/prj_views.py:525`                   | The full member roster of the requested project: `attendee__id` and `attendee__username` for every ProjectMembers row (no email).                           |
| ✅ api #267     | `ProjectTagsView.put (delete and post are identically unguarded)` | `/api/v2/project/tag/`                          | `origin/views/project/prj_views.py:602`                   | Renames/recolors a tag and then rewrites `TaskMaster.tags` on every task in the target project; DELETE removes the tag from every task's JSON. Response …   |
| ✅ api #256     | `ProjectMilestonesView.get`                                       | `GET /api/v2/milestone/list/?project_id=`       | `origin/views/task/milestone_views.py:164`                | Full milestone list for the given project: title, description (BlockNote body), status, priority, dates, tags, links, customFieldValues, sprint/team ids…   |
| ✅ api #256     | `MilestoneView.post`                                              | `POST /api/v2/milestone/`                       | `origin/views/task/milestone_views.py:235`                | The created milestone via \_serialize_milestone — same payload as above, enumerating reporter/assignees/collaborators with email. Side effect: writes a M…  |
| ✅ api #256     | `SprintConfigView.get`                                            | `GET /api/v2/sprint/config/?project_id=`        | `origin/views/task/sprint_views.py:242`                   | projectId, teamId, durationDays, anchorDate, autoRoll, upcomingHorizon. No PII, but teamId (sprint_views.py:259) is the tenant's team UUID — the exact v…   |
| ✅ api #266     | `GetTaskByThreadIdView.get`                                       | `/api/v2/task/getTaskByThreadId/`               | `origin/views/task/task_views.py:1121`                    | The full task linked to a chat thread: body JSON, tags, links, customFieldValues, assignee + reporter + collaborators each with userEmail, and attachmen…   |
| ✅ api #266     | `GetTaskView.get`                                                 | `/api/v2/task/getTask/`                         | `origin/views/task/task_views.py:1329`                    | One full task: body JSON content, links, tags, customFieldValues, and assignee + reporter + every collaborator with userEmail. Attachments are inlined a…   |
| ✅ api #254     | `GetMyAssignedTasksView.get`                                      | `/api/v2/task/getMyAssignedTasks/`              | `origin/views/task/task_views.py:1605`                    | Every task assigned to the named user in the named team: title, displayId, status, priority, dates, tags, projectId, threadId, plus assigneeEmail / assi…   |
| ✅ api #266     | `TaskCommentsView.get`                                            | `/api/v2/task/comment/`                         | `origin/views/task/task_views.py:2025`                    | Every non-deleted comment on the given task: commentBody (full text), senderId (UUID), senderName, timestamps, plus every reaction with reactor userName…   |
| ✅ api #266     | `TaskDependencyView.get`                                          | `/api/v2/task/dependency/list/`                 | `origin/views/task/task_views.py:2347`                    | For the given task, both dependency directions; each edge is hydrated via \_hydrate_dependency_ref into dependencyId, otherTaskId, displayId, projectId, …  |
| ✅ api #255     | `TaskDependencyBatchListView.get`                                 | `/api/v2/task/dependency/list-for-tasks/`       | `origin/views/task/task_views.py:2493`                    | The same dependency-ref payload (otherTaskId, displayId, projectId, projectName, title, status, assigneeUserId) for up to 500 task ids per request. No e…   |
| ✅ api #266     | `GetTeamTasksView.get`                                            | `/api/v2/task/getTeamTasks/`                    | `origin/views/task/task_views.py:840`                     | Every task row in the named team: title, status, priority, dates, tags, links, customFieldValues, projectId, threadId AND assigneeEmail / assigneeName /…   |
| ✅ api #266, then deleted     | `GetTeamTasksByTagView.get`                                       | `/api/v2/task/getTeamTasksByTag/`               | `origin/views/task/task_views.py:912`                     | Every tagged task in the team grouped by project: projectId, projectName, tag names/colors, and taskId/title/status for each. No email or body content. **Deleted by MIP-741**: it listed one task per tag and nothing called it, so there is nothing left to guard. |
| ✅ api #266     | `ChildTaskView.get`                                               | `/api/v2/task/childTasks/`                      | `origin/views/task/task_views.py:966`                     | All direct sub-tasks of the given parent: task id, displayId, title, status, tags, project id/name/code, and the assignee block containing userEmail (PII). |

## Medium (19) — the guest-collaborator surface

These were filed as "returns team-wide data to a _verified team member_" —
the endpoints a project-scoped guest must not reach, rather than live leaks.

**That framing was too generous, and working the tier is what showed it.**
Four of the nineteen turned out to be live cross-tenant defects, not
guest-scope questions at all:

- `GithubWebhookView.post` resolved tasks install-wide from a branch name, so
  a merged PR closed **another customer's** task — and the trigger needs no
  Genos account, only push access to any connected repo. The worst row in the
  audit was in its lowest actionable tier.
- `ChannelListView.post` gated the _caller_ and then resolved counterparties
  out of `User.objects` with no scope — a cross-tenant **write**, creating a
  real channel and `ChannelMember` row for someone in another org.
- `serve_media` authenticated without authorizing, which its own docstring
  said. Production had a `gcp-service-account-key.json` behind it.
- `ProjectTagsView.get` had no membership check while `ProjectTagsView.post`,
  on the same class, already had one.

The lesson is the one this document already records for the `high` tier, in
the other direction: **severity assigned from a summary is as unreliable as a
finding assigned from a summary.** Six `high` rows were over-rated; four
`medium` rows were under-rated. The over-rated ones cost a wasted change; the
under-rated ones shipped a live hole with a rationale attached.

| Status      | Endpoint                                                | File                                             | Note                                                                                                                                                                                                                                                                               |
| ----------- | ------------------------------------------------------- | ------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| ✅ api #271 | `ChannelListView.post` (`_create_dm` / `_create_group`) | `origin/views/chat/channel_views.py:243`         | **Live cross-tenant write.** Counterparties now need `is_team_participant`. Also fixed four 500s on malformed UUIDs.                                                                                                                                                               |
| ✅ api #270 | `serve_media`                                           | `origin/views/common/media_views.py:98`          | **Live.** Every protected path now borrows its owning object's ACL. Normalize-once, or `..` hops between path families.                                                                                                                                                            |
| ✅ api #272 | `ProjectTagsView.get`                                   | `origin/views/project/prj_views.py:574`          | **Live.** The sibling `post` was already guarded; only the read forgot.                                                                                                                                                                                                            |
| ✅ api #272 | `ProjectLabelsView.get`                                 | `origin/views/project/prj_views.py:1667`         | Docstring claimed "any authenticated team member"; the handler enforced only the first half.                                                                                                                                                                                       |
| ✅ api #272 | `CheckTeamExistsView.get`                               | `origin/views/common/team_views.py:238`          | **Not an omission** — backs join-by-id, where the caller is deliberately not a member. Payload narrowed instead: no `teamOwnerId`.                                                                                                                                                 |
| ✅ api #269 | `InboxItemView.post`                                    | `origin/views/common/inbox_views.py:23`          | Sender was taken from the request body — a forged inbox item is phishing inside the product, wearing a colleague's name.                                                                                                                                                           |
| ✅ api #269 | `InboxItemForJoinTeamRequestView.post`                  | `origin/views/common/inbox_views.py:158`         | Team-membership check deliberately NOT added — asking to join a team you are not in is the endpoint's purpose.                                                                                                                                                                     |
| ✅ api #269 | `InboxItemForJoinProjectRequestView.post`               | `origin/views/common/inbox_views.py:216`         | Sender forgery + team scope.                                                                                                                                                                                                                                                       |
| ✅ api #269 | `InboxItemForJoinGMRequestView.post`                    | `origin/views/common/inbox_views.py:369`         | Sender forgery + team scope.                                                                                                                                                                                                                                                       |
| ✅ api #269 | `GithubPullsForTasksView.get`                           | `origin/views/common/github_views.py:1105`       | Narrows rather than refuses — one stray id must not blank a whole PR column.                                                                                                                                                                                                       |
| ✅ api #269 | `GithubBranchesForTaskView.get`                         | `origin/views/common/github_views.py:987`        | 404 on a task the caller cannot see.                                                                                                                                                                                                                                               |
| ✅ api #269 | `MilestoneBurndownView.get`                             | `origin/views/task/task_activity_views.py:234`   | Batch ids narrowed via `can_access_task`.                                                                                                                                                                                                                                          |
| ✅ api #269 | `TaskVelocityView.get`                                  | `origin/views/task/task_activity_views.py:370`   | Same.                                                                                                                                                                                                                                                                              |
| ✅ api #269 | `GetProjectTasksView.get`                               | `origin/views/task/task_views.py:1496`           | 404 for a project the caller is not in.                                                                                                                                                                                                                                            |
| ✅ api #269 | `TaskCommentMentionView.get`                            | `origin/views/task/task_views.py:2220`           | Same.                                                                                                                                                                                                                                                                              |
| ✅ api #265 | `MentionGroupMembersView.get`                           | `origin/views/common/mention_group_views.py:235` | A mention group's member list is an org chart. Guests refused outright, not narrowed.                                                                                                                                                                                              |
| ✅ api #265 | `MentionGroupResolveView.post`                          | `origin/views/common/mention_group_views.py:265` | The worst shape here — a _list_ of ids, so one request enumerated several teams.                                                                                                                                                                                                   |
| ✅ api #259 | `SearchTeamMembersAndGroupsView.get`                    | `origin/views/chat/search_views_v3.py:31`        | Closed by the guest-scoped roster work rather than the remediation series.                                                                                                                                                                                                         |
| ✅ api #273 | `GithubWebhookView.post`                                | `origin/views/common/github_views.py:519`        | **Live cross-tenant write, by an actor with no Genos account.** Task resolution scanned `TaskMaster` install-wide, matching display id against a branch name; one shared webhook secret signs every repo. Now scoped via the repo's registration. Was filed as medium — see above. |

- `MilestoneBurndownView.get` — `origin/views/task/task_activity_views.py:234` — Aggregate only: `total` (how many of the requested ids actually exist) and a dense daily `remaining` series
- `TaskVelocityView.get` — `origin/views/task/task_activity_views.py:370` — Aggregate only: per-bucket counts of created / started / closed / updated distinct tasks
- `GetProjectTasksView.get` — `origin/views/task/task_views.py:1496` — The entire task list for a project — title, displayId, status, priority, dates, tags, milestone/sprint ids, customFieldV
- `TaskCommentMentionView.get` — `origin/views/task/task_views.py:2220` — A flat list of mentioned_user_id UUIDs for the given team/task/comment

---

## Correctly scoped — the patterns worth copying

124 endpoints came back clean. Three reference implementations:

- **v3 chat** (`views/chat/channel_views.py`) — `_get_channel_for_user`
  fetches and authorizes in one indexed query and raises 404, never 403, so
  channel existence doesn't leak. The cleanest layer in the codebase.
- **The note domain** — uniformly gated by `validate_request_user` plus a
  role resolver (`require_read_role` / `readable_team_folder_roles`).
- **`task_views.TaskMetaView`** — derives `project_ids` from `ProjectMembers`
  for `request.user`, then filters. This is the shape every team-wide task
  list should have had.

## Method

Nine parallel passes over `origin/views/**` and `origin/search_engine/**`,
one per view-file group, each required to quote the decisive filter line;
then an adversarial pass over every critical/high finding, prompted to
_refute_ and to default to refuted when uncertain. Then hand verification of
a sample, which is what caught the `UserProfileView.put` false positive.

Reproduce or extend: the workflow script is in the session's
`workflows/scripts/` directory as `acl-endpoint-audit-*.js`.
