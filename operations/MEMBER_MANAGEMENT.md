# Member management: who can add, remove and cut off whom (MIP-1371)

Teams, projects and group chats (GM) each have an **owner**, **editors** and **viewers**; a project can
also have **guests**. This is what an owner or editor can do to other members, what happens to the
person who is removed, and what the team can see and end of the integrations its members connected.
The role vocabulary is `genos-api/origin/services/member_roles.py`; the removal cleanup is
`origin/services/member_removal.py`.

## 1. Who may remove whom

One rule for all three places, `can_remove_member(actor, target)`, on resolved roles (the owner's
stored column value is `viewer`, so a role is always read through `resolve_*_role`):

| The actor is    | May remove              |
| --------------- | ----------------------- |
| Owner           | anyone except the owner |
| Editor          | viewers and guests only |
| Viewer or guest | no one                  |

Nobody removes **themselves** this way (that is **Leave**), and the owner can be neither removed nor
leave: transfer ownership first. The reason an editor cannot remove another editor is the same one
that kept team API keys owner-only: it is a dispute between peers with nobody above them to appeal
to. A request the caller may not make is answered like one about something that does not exist
(404), so a member learns nothing about people they may not remove.

| Where                   | Endpoint                                                                           | Notes                                                                                                      |
| ----------------------- | ---------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| Team                    | `POST /api/v2/team/member/remove/` `{team_id, user_id, unassign_open_tasks}`       | `GET` with the same ids returns `openWork` for the confirm dialog                                          |
| Project                 | `POST /api/v2/project/member/remove/` `{project_id, user_id, unassign_open_tasks}` | same `GET`; counts the work **in that project**                                                            |
| Group chat              | `DELETE /api/v3/channels/{id}/members/{user}/`                                     | existed; now follows the same rule. The channel owner cannot leave either. A manager's removal is recorded |
| Project, from an AI app | `manage_project_members` `action: "remove"`                                        | the same service; destructive on MCP, so it needs the key's opt-in                                         |

`unassign_open_tasks` is read as a literal `true` only. The app ticks it by default.

## 2. What a removal does

**A team removal** runs `remove_team_member` (the cascade Leave runs): the team row is soft-deleted
(so they can be invited again), their project memberships and chat memberships in the team go, their
folder permissions go, cross-team shares they carried are withdrawn, their **team-bound API keys are
revoked**, and the seat count follows. On top of that, `member_removal`:

- **Open work.** If asked, their open tasks and milestones are unassigned (one save per task, so the
  activity feed and the other receivers see it like any edit). Closed and deleted work keeps its
  assignee: that is history.
- **Pending requests.** Join requests they sent (team, project, group chat) and that are still
  pending are marked `rejected`, so approving one later cannot put them back. A project removal
  withdraws only requests for that project.
- **Search.** A task's assignee and reporter are in its search ACL even outside the project; they now
  stay only while the person is still on the team (`active_team_member_ids`, in the task chunker and
  `task_acl_user_ids`). The projects they appear on as assignee or reporter are marked for an ACL
  refresh.
- **Connected AI apps.** Their MCP connections drop this team at once (`prune_user_connections`),
  instead of at the next call within the hour.
- **Calendar.** Google Calendar auto-sync stops following tasks whose assignee has left the team.
  An event already on their own calendar stays there.
- **Trail.** A `member.removed` security event with `via: "removed"`, the scope (`team`, `project` or
  `chat`), their role and what was unassigned; the actor is the person who removed them. A Leave
  records `via: "left"`.

**A project removal** deletes the `ProjectMembers` row (there is no soft delete); its receivers take
the person out of the project's chat and mark the project for a search ACL refresh. They stay in the
team and keep their other projects.

## 3. What the person's open browser does

Deleting a row does not end a socket that has already joined a room, so before MIP-1371 the person
kept receiving a project's task events and a chat's messages until they reconnected. After the
removal commits, genos-api calls `POST /internal/membership/removed` on genos-sockets (signed with
`SOCKETS_INTERNAL_SECRET`, like the task-comment push), naming the user, the scope and the projects
and chats lost. Sockets takes that person's open sockets out of those rooms on both namespaces (a team
removal also leaves the team's own room, never the person's own user room) and sends
`membership.removed` to their user room. The app then re-reads its chat list, and if the team they
are working in is the one they lost it forgets the saved team and reloads. See
`genos-sockets/README.md` and `WEBSOCKET_EVENTS.md`.

**Leaving on their own (MIP-2706).** The three self-leave paths send the same push, so a second
tab or device stops receiving too: a chat (member `DELETE` of oneself), a project
(`/api/v2/project/leave/`, with its project chat) and a team (`/api/v2/team/leave/`, every project and
chat of the team). The team leave uses scope `channel`, never `team`: the leaving tab navigates to
`/jointeam` itself, and a `team` notice would load `/workspace` over it. `leaveTeamRoom: true` takes
the sockets out of the team's room instead, so the person's other open tabs re-read their chat list
but do not reload.

**Cross-team shares (MIP-2684).** The same push is sent when a person from another team loses a
shared chat or project: stop sharing, removing one participant, ending the team connection, and
their own team removing them or them leaving it (`origin/services/external_grants.py`,
`cut_off_sockets`). It names the **host** team's objects (a project with its project chat) and never
uses scope `team`. When they then have nothing left in the host team, the push also carries
`leaveTeamRoom: true`, so a person who had switched into that team's workspace stops hearing its
members' presence. A shared note folder has no socket room: genos-collab re-checks access every
60 s.

## 4. Integrations: what the team can see and end

| Integration                                                                       | Seen by                                      | Ended by                                                                                                                                |
| --------------------------------------------------------------------------------- | -------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| Team API keys (`GET/DELETE /api/v2/team/api-keys/`)                               | owner and editors; each row says `revocable` | the owner any key; an editor a viewer's or their own                                                                                    |
| Connected AI apps (`GET/DELETE /api/v2/team/mcp-connections/`)                    | owner and editors                            | the same rule. Ending removes **only this team** from the app: the person's other teams keep working, and an app left with no team ends |
| Pending invites (`GET /api/v2/team/invites/`, `POST /api/v2/team/invite/revoke/`) | owner and editors                            | owner, editors, or the person who sent that invite; the link stops working at once                                                      |
| Personal API tokens, Google and GitHub accounts                                   | the person only                              | the person only (they span their other teams)                                                                                           |

The security log stays owner-only. A removed member's **personal** tokens are not revoked: each request
re-checks team membership, so they stop working for this team on their own. If the person who
registered a GitHub webhook is removed, that team's PR auto-sync stops silently (known, not changed).

## 5. Not done, on purpose

Suspending a member without removing them, bulk removal, and handing a removed person's work to
someone else. Making `@` mentions in to-do notes notify anyone is separate (to-dos notify no one).
