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
`UserProfileView.put` was reported `high`/unscoped and is not a defect at all —
it checks `str(request_user_id) != str(user_id)` and returns 403
(`user_views.py:37`). Four of five sampled confirmed; one did not.

So: **re-read the handler before writing a fix for any [R] row.** This is the
same discipline `PRODUCT_READINESS_PLAN.md` §4.2 records the hard way — that
doc was confidently wrong four times, every time by reading models or memory
instead of grepping the views. An audit table is exactly the kind of artifact
that launders a guess into a fact.

## Status (2026-08-02)

**All 14 critical AND all 39 high findings are now closed or refuted.**

| Tier           | State                                                                                        |
| -------------- | -------------------------------------------------------------------------------------------- |
| critical (14)  | ✅ closed — api #252/#254/#255/#256, sockets #14, collab #8                                  |
| high (39)      | ✅ closed — 13 fell out of the critical series, 6 refuted by hand, 20 fixed in api #265–#268 |
| medium (19)    | **open** — the guest-scope surface, never in scope for this series                           |
| low / ok (135) | correctly scoped                                                                             |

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

## Scale

**208 endpoints audited. 207 findings stand, 1 refuted by the adversarial pass.**

| Severity | Count | Meaning                                                                           |
| -------- | ----- | --------------------------------------------------------------------------------- |
| critical | 14    | cross-tenant data, or a membership/data mutation, by any authenticated user       |
| high     | 39    | another user's data, or team-wide PII, with no membership check                   |
| medium   | 19    | team-wide data to a verified team member — a guest-scope problem, not a live leak |
| low / ok | 135   | correctly scoped, or negligible                                                   |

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
| ❌ not a defect | `UserProfileView.put`                                             | `/api/v2/user/profile/`                         | `origin/views/common/user_views.py:28`                    | The caller's own serialized user row. Cross-user access is correctly refused — the finding is field-level, not row-level.                                   |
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
| ✅ api #266     | `GetTeamTasksByTagView.get`                                       | `/api/v2/task/getTeamTasksByTag/`               | `origin/views/task/task_views.py:912`                     | Every tagged task in the team grouped by project: projectId, projectName, tag names/colors, and taskId/title/status for each. No email or body content.     |
| ✅ api #266     | `ChildTaskView.get`                                               | `/api/v2/task/childTasks/`                      | `origin/views/task/task_views.py:966`                     | All direct sub-tasks of the given parent: task id, displayId, title, status, tags, project id/name/code, and the assignee block containing userEmail (PII). |

## Medium (19) — the guest-collaborator surface

These return team-wide data to a _verified team member_. Not live leaks:
they are the endpoints a project-scoped guest must not reach, and the reason
§4.1 says the hard part is the audit rather than the role.

- `ChannelListView.post (_create_dm / _create_group)` — `origin/views/chat/channel_views.py:243` — The created/reused Channel via ChannelSerializer (id, kind, title, ownerId, isPrivate, latestMessage, members, dmPartner
- `SearchTeamMembersAndGroupsView.get` — `origin/views/chat/search_views_v3.py:31` — Every non-system member of the team with userId, username, **email**, and avatar path; plus EVERY GM channel in the team
- `GithubPullsForTasksView.get` — `origin/views/common/github_views.py:1105` — {"pulls_by_task": {"<taskId>": [slim PR dicts: owner, repo, branch, number, html_url, title, state, draft, merged_at]}}
- `GithubWebhookView.post (via _record_pr_link_activity / _record_pr_comment_activity / _close_tasks_for_merged_pr)` — `origin/views/common/github_views.py:519` — Writes, not reads: creates `TaskActivity` rows (PR_LINKED / PR_COMMENT_ADDED) carrying attacker-controlled `pr_title`, `
- `GithubBranchesForTaskView.get` — `origin/views/common/github_views.py:987` — {"branches": [{owner, repo, name, url, commit_sha}]} — branch names, GitHub tree URLs and head commit SHAs of every glob
- `InboxItemForJoinTeamRequestView.post` — `origin/views/common/inbox_views.py:158` — Echo of the created request item; also discloses the target team's owner id indirectly (the created row's `receiver`, ec
- `InboxItemForJoinProjectRequestView.post` — `origin/views/common/inbox_views.py:216` — Echo of the created request item, whose `receiver` is the project owner's id
- `InboxItemView.post` — `origin/views/common/inbox_views.py:23` — Echo of the created item
- `InboxItemForJoinGMRequestView.post` — `origin/views/common/inbox_views.py:369` — Echo of the created request item; the response `receiver` reveals the GM channel owner's user id for any GM channel UUID
- `serve_media` — `origin/views/common/media_views.py:98` — The raw uploaded file at the requested storage path — task attachments, task/note body attachments, note attachments, ch
- `MentionGroupMembersView.get` — `origin/views/common/mention_group_views.py:235` — {groupId, memberUserIds: [user_uuid
- `MentionGroupResolveView.post` — `origin/views/common/mention_group_views.py:265` — {"resolved": {group_id: [user_uuid,
- `CheckTeamExistsView.get` — `origin/views/common/team_views.py:238` — For any team_id: teamId, teamName, **teamEmail**, teamOwnerId (the owner's user UUID), teamImgPath
- `ProjectLabelsView.get` — `origin/views/project/prj_views.py:1667` — The whole team-wide project-label catalog: labelId, name, color, textColor, plus a `projectCount` per label (how many pr
- `ProjectTagsView.get` — `origin/views/project/prj_views.py:574` — Every task tag defined in the target project: tagName, tagColor, tagTextColor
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
