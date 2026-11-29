# Cross-team sharing

**Shipped August 2026.** How a team lends one chat, one project, or one note
folder to another organization — and why that took two new tables and almost no
new enforcement.

Read [`ACL_AUDIT.md`](ACL_AUDIT.md) first if you are about to change any of
this. The rule that document keeps re-learning applies here more than anywhere:
**read the handler, not the summary.** Including this summary.

## The claim

Genos already had the hard part. A **guest** is a `CustomUser` with
`ProjectMembers` rows and **no `TeamMembers` row**, and that absence *is* the
security model — the team-wide gates deny an outsider without knowing outsiders
exist ([`PRODUCT_READINESS_PLAN.md`](PRODUCT_READINESS_PLAN.md) §4.1). Task
files, task notes, comments, activity, collaborative editing and the OpenSearch
ACL all resolve through per-object membership.

So cross-team sharing adds **two layers above** that model and changes almost
nothing inside it:

| Table | Says | Grants |
| --- | --- | --- |
| `TeamConnection` | "team A and team B have agreed to work together" | nothing |
| `ExternalGrant` | "team B may participate in object X, owned by team A" | nothing directly |

Access itself is written as **the row types that already existed**:
`ChannelMember`, `ProjectMembers` (role `guest`), `NoteFolderPermission`. An
external member of a shared project literally becomes a guest of the host team,
which is why `can_access_task`, `get_effective_role`, `serve_media`, the search
`acl_user_ids` filter and genos-collab's access check needed no change at all.

**If a change here needs new ACL semantics, the design has drifted.** That is
the sentence to argue with before writing the code.

## Two approvals, then never again

```
1. Connect the teams.   A requests → B's owner/editor approves.   Once per pair.
2. Grant the object.    A offers project X to B → B accepts,
                        and the accepter is admitted by that act. Once per object.
   ────────────────────────────────────────────────────────────────────────────
3. Roster.              B's owner/editors add and remove B's OWN people,
                        any time, with no request back to A.       Repeatedly.
```

Step 3 is the point of the design. A share between two organizations that
needed a signature per head would not be used, and by step 3 the host has
already consented to the thing that matters: which team, which object, up to
which role.

Step 2 admitting its own accepter is not a convenience. Accepting used to admit
**nobody**, and the roster that admits people lives inside the shared object's
own profile — which you need access to open. The only way to use a share was to
already be using it. `respond_to_grant` therefore writes the accepter's
participation row at the ceiling, and one person having reached the object is
what makes step 3 possible at all.

No new role was added. `MANAGER_ROLES = (OWNER, EDITOR)` in
`origin/services/member_roles.py` already means "may administer", and
`can_manage(resolve_team_role(guest_team, actor))` is the whole check. It reads
identically for chats, projects and folders.

Three bounds are what make one-time consent sound rather than sloppy:

1. **Only members of the guest team may be admitted** — re-checked against live
   membership on every add, so a grant cannot be re-shared onward to a third
   organization.
2. **`role_ceiling` clamps** (`viewer` or `editor`). The guest team chooses
   within what the host allowed. A new object share defaults to **`viewer`**
   (MIP-2340); creating an external chat still defaults to `editor`. Existing
   shares keep what they stored. A `viewer` ceiling also stops their writes:
   see "View only is enforced on every write" below.
   **Raising** a ceiling promotes the people already admitted (otherwise the
   control appears to do nothing, and the guest team's only route to the new
   role is for their manager to eject each colleague and re-add them).
   **Lowering** to `viewer` takes writing away at once (MIP-2571): every write
   asks the grant's current ceiling. The participation rows are not rewritten.
   `set_role_ceiling` rewrites `participant_ids(grant)` only, never every row on
   the object: the host's own people hold rows there too, and restamping one of
   those would mark a colleague as an external guest of their own project.
3. **Revoking deletes rows.** A share may be withdrawn by either side's
   managers. A whole **connection** may only be ended by a team **owner**, on
   either side: declining a connection costs nothing, but ending one deletes
   live access for everybody in every share it carries, in both companies, with
   no way back but to negotiate it again. Either side may still make that call,
   because a connection is mutual and neither party should need the other's
   agreement to walk away. `revoke_connection` raises `not_the_owner` (403) for
   anyone else, including a host editor.

The host keeps a **veto, not a pen**: it may remove one individual participant
(so ejecting a person is not the same as ending the share) but may never add the
other organization's people. That asymmetry is `add_external_participants` being
guest-managers-only while `remove_external_participants` accepts either side.

### A person in both teams (MIP-2707)

A share gives nothing to, and takes nothing from, a member of the **host** team. The participation
rows do not record who wrote them (only a note folder row does), so the two cases are kept apart at
the door:

- **Admission skips them.** Accepting, adding a person and raising the ceiling write nothing for a
  host-team member. The call succeeds and they are left out of `admitted`. The host adds them to
  the object the usual way (on an external chat too).
- **Ending access leaves their own rows.** Revoking a share or a connection, leaving the guest team
  and the guest team's remove button do not touch a host-team member's membership.
- **A guest who later joins the host team** still loses what the share gave them, when it is still
  recognisably the share's: a project row with the `guest` role, a folder row marked
  `external_grant`, or a chat row older than their membership of the host team. A project role or
  folder access the host sets afterwards makes the row the host's.

Limits: a row written before this change by admitting someone who was **already** in both teams
cannot be told from one the host gave (chats), so it now stays when the share ends. A chat row the
share wrote stays the share's even if the host later changes its chat role. A person who left the
host team and rejoins it keeps their first join date, so a chat row a share wrote in between counts
as the host's.

## Nothing re-checks a grant at read time

This is the sharpest thing to know before touching the code, and the most likely
way to introduce a silent hole.

Access lives in the derived rows. `get_effective_role` in
`origin/views/utils/note_role.py` does **not** re-check team membership for an
explicit grant, and neither does anything else. Flipping `ExternalGrant.status`
to `revoked` while the derived rows survive therefore revokes **nothing**.

Hence two cascades, both in `origin/services/external_grants.py`:

- **Consent withdrawn** — `revoke_grant` (and `revoke_connection` above it) drops
  every participation row it authorized, then flips status. Both report how many
  rows went, so the UI can say what actually happened.
- **The roster changed** — `drop_team_member_participation` runs when a
  `TeamMembers` row in the guest team is soft-deleted, called from
  `origin/services/team_membership.remove_team_member` (hooked at the departure
  itself, not via a signal, so it is visible where the leave is written).

The second cascade exists *because* of delegation. Under per-person approval it
would not be needed; with the guest team's roster as the source of truth for who
reaches the host's data, someone who leaves team B would otherwise keep team A's
project indefinitely.

## Where the code is

### genos-api

| Concern | File |
| --- | --- |
| Models | `origin/models/common/team_models.py` — `TeamConnection`, `ExternalGrant`, `ShareStatus` |
| Connection lifecycle | `origin/services/team_connection.py` |
| Grants + delegated roster + cascades + presence audience | `origin/services/external_grants.py` |
| Membership predicates, the people directory, reachable projects | `origin/views/utils/scope_guards.py` |
| Endpoints | `origin/views/common/team_connection_views.py` |
| Roster incl. the other teams' people | `origin/views/common/team_views.py` — `_external_people_rows` |
| Heartbeat audience | `origin/views/common/notification_views.py` — `PresenceAudienceView` |
| Inbox notices | `item_type` 7 (connection request), 8 (share offer) |

`TeamConnection` stores its pair **normalized** (`team_lo` / `team_hi` sorted) so
A→B and B→A collapse to one row — the same trick as `ChannelDirectPair`. "The
other team" is therefore derived per viewer, not read off a field.

An `ExternalGrant` is unique on (guest team, object): a standing fact about that
pair, not a log of attempts, so re-offering after a decline reuses the row.

The object's owning team is always **resolved from the object**
(`_resolve_object_team`), never trusted from the request. Trusting it would let
any manager grant another tenant's project to their own team — the
request-supplied `team_id` problem the ACL audit was about, in a new place.

### Endpoints

```
GET    /api/v2/team/connection/?team_id=       this team's connections
POST   /api/v2/team/connection/                ask another team to connect
POST   /api/v2/team/connection/respond/        approve or decline (the asked side)
POST   /api/v2/team/connection/revoke/         end it, and every share in it

GET    /api/v2/team/share/?team_id=            shares given and received
POST   /api/v2/team/share/                     offer an object to a connected team
PUT    /api/v2/team/share/                     change a share's role ceiling
POST   /api/v2/team/share/respond/             the guest team accepts or declines
POST   /api/v2/team/share/revoke/              withdraw one share
GET    /api/v2/team/share/object/              who is this object shared with
GET    /api/v2/team/share/participants/        who from the guest team is in
POST   /api/v2/team/share/participants/        admit people   (guest managers)
DELETE /api/v2/team/share/participants/        withdraw people (either side)

GET    /api/v3/channels/<id>/shares/           the same, keyed on a channel

GET    /api/v2/team/notice/                    the card(s) to relay live
GET    /api/v2/user/presence/teams/            which team rooms my heartbeat belongs in
```

Authorization lives in the **services**, not the views. The views resolve ids,
translate error codes and shape payloads; every "may you" question is answered
one layer down, where a new endpoint cannot forget it. Error codes map to status
the usual way — 404 for anything that must not confirm existence
(`not_found`, `not_owned`, `bad_object`, `team_unavailable`), 403 only for
`not_a_manager` and `not_the_owner`, where the caller has already proved they
belong.

`/team/share/object/` exists for one case a team-keyed lookup cannot serve: an
external participant reads a shared project or folder while switched into the
**host** team's shell and belongs to neither team, so a query gated on
membership of the team named in it refuses them their own share.

### genos-frontend

| Surface | File |
| --- | --- |
| Connected teams (team profile) | `features/admin/components/team/ConnectedTeamsPanel.tsx`, `useTeamConnections.ts` |
| Per-object share panel (all three) | `components/ui/sharing/ObjectSharesPanel.tsx`, `features/admin/components/team/ObjectSharesSection.tsx`, `useObjectShares.ts` |
| API client | `features/admin/services/teamConnections.ts` |
| External chat create / manage | `features/chat/components/modals/ModalCreateGM.tsx`, `ModalGMProfile.tsx`, `ExternalSharesPanel.tsx` |
| Guest-team awareness | `types/admin.ts` (`Team.isGuest`), `hooks/common/useTeamManagement.ts`, `features/admin/services/switchTeam.ts` |
| "Shared with you" labels in the lists | `features/tasks/components/ProjectIdentityRow.tsx`, `features/chat/components/sidebar/ChatListItemTitle.tsx`, `features/notes/team-notes/components/TeamNoteFolderTree.tsx` |
| Inbox request cards | `features/inbox/components/InboxBubble.tsx`, `InboxCrossTeamChips.tsx` |
| People from another team | the roster itself (`isExternal` / `homeTeam*` on `UserProps`), plus `components/ui/avatars/userDirectory.ts` as the fallback `useUserProfile` consults |
| The external mark | `components/ui/misc/ExternalChip.tsx`, `features/chat/components/shared/ExternalChatChip.tsx`, the team badge in `components/ui/avatars/UserAvatar.tsx` |
| Add-member pickers | `components/ui/PersonPicker.tsx` (the autocomplete) filtered by `utils/teamRoster.ts` (`ownTeamOnly`), applied in every add/invite modal |
| A shared folder in the guest's sidebar | `features/notes/team-notes/utils/guestFolders.ts`, used by `NoteSidebar` + the `isSelected` override on `NoteTypeSection` |
| Presence + cache rules | `db/workers/handlers/users.handlers.ts`, `db/workers/handlers/tasks.handlers.ts`, `db/repositories/checkpoints.ts` |
| Sharing a folder as you create it | `features/notes/team-notes/modals/ModalTeamFolderName.tsx`, the submit in `features/notes/common/components/NoteSidebar.tsx` |
| The live relay's socket | a required prop on `ObjectSharesSection`, from `ModalProjectProfile` and `ModalTeamFolderMembers`; the inbox re-pull in `App`'s `onIDBRefreshed` |

`canAdmit` and `canSetCeiling` are computed **server-side**
(`visible_shares_for_object`) so "only that guest team's managers may add
people" and "only the host decides how much they may do" each have one
definition.

Three pieces of copy in these surfaces are load-bearing, because each replaced a
sentence that was false to somebody:

- **A share row names both teams** (`ownerTeamName` → `teamName`). It used to
  say "You shared this" or "They shared this with you" off `side` alone, which
  is a claim about the READER — so it contradicted itself for anyone who belongs
  to both teams, which during a rollout is everybody testing it. Two team names
  cannot be wrong for any reader. `side` is still what decides which controls to
  render.
- **A connected-team row is chipped Owner or Guest**, and the chip is always
  about the OTHER team: they host work we were let into, or they work in ours.
  Both false is a real third state (connected, nothing shared yet) and gets no
  chip. An absent chip used to carry the guest case, which read as the reader's
  own team being labelled owner.
- **Disconnect is offered to the team owner only**, matching what the server
  will do, and stays behind `ModalLeaveConfirm` reporting how many participants
  the cascade withdrew.

Cross-team people cannot come from `teamMemberProfiles` *alone*: it is one
team's roster, so a guest asking it about the host's owner got `undefined`,
which renders as a nameless row with a "?" avatar — and that hit the GM owner
field, the GM member list, message bubbles and task assignees in shared
projects. `userDirectory` keeps the identities that already ride along on
payloads the reader is entitled to (`ChannelMember.user`, `Message.sender`, a
share's participants) and `useUserProfile` falls back to it, roster first. It
fetches nothing, so it fills in whoever happens to have been mentioned, and
carries no team and no presence. **The People from another team** section below
is what made the roster itself answer.

### genos-sockets, genos-collab

Rooms, message delivery and document access are **unchanged**: rooms are
`channel:{kind}:{id}`, authorization is membership from Django, and genos-collab
authorizes every document open against `collab/access/check/` and fails closed.

Two additions. The relay described in **How the other side finds out**
(`socketio_events/cross_team_notice_handlers.py`, event
`cross_team_request_notice`), and the heartbeat audience in
`socketio_events/heartbeat_handlers.py`, which asks
`user/presence/teams/` which team rooms to publish a status into instead of
assuming they are the sender's own (see **People from another team**).

## How the other side finds out

Both approvals are useless if the team being asked never sees the request, and
the first cut of this feature failed at exactly that. Three things had to be
true, and each was wrong in its own way:

**The card has to render.** `item_body` must be **BlockNote blocks**. The inbox
renders it through the message preview and reads structured fields from
`item_optionals`; a `{"title", "text"}` dict is the digest's shape (item type 6)
and only the digest card knows how to draw it, so a dict here is an empty card.
Bodies are built in `origin/services/cross_team_notices.py`.

**The card has to be answerable.** `InboxBubble` decides both the type chip and
whether to show Approve/Reject from the item type; 7 and 8 fell outside its
range, so they rendered as bordered boxes with a date. They answer over **HTTP**
(`/team/connection/respond/`, `/team/share/respond/`) like the ownership claim,
not over a socket event, and the answer is written back to IndexedDB by the card
itself — otherwise a recycled row comes back offering Approve on a settled
request.

**Somebody has to push it.** Inbox types 1-4 are filed BY genos-sockets, which
sends the row to the receiver in the same breath. These are filed by Django, so:

- the notice is created inside the service that creates the thing —
  `offer_grant`, `respond_to_grant`, `request_connection`'s endpoint,
  `respond_to_connection`. **Not in the views**: external-chat creation calls
  `offer_grant` directly, and when the view owned the notice, that path silently
  told nobody. One choke point per event, or the next path repeats it.
- web push and email ride along via `schedule_push_for_inbox_item`.
- live delivery is a relay: the requester's client emits
  `cross_team_request_notice` with only an id (`connectionId`, `grantId`, or the
  `objectType`/`objectId` of a just-created object — an external chat can owe
  three teams a card and its creator never sees the grant ids). genos-sockets
  reads the payload back from `GET /api/v2/team/notice/` **with the caller's own
  token**, which returns notices only to the side that asked and only while they
  are unanswered, then `send()`s to each receiver's personal room.

Answers travel back the same way as activity rows (item type 0, `kind`
`team_connection_answer` / `external_share_answer`). Not decoration: a decline
is deliberately withheld from the asking side's lists, so without the activity
a "no" is indistinguishable from "not yet".

Accepting the relay's body from the client would make the event a way to push
arbitrary inbox content at any user, which is why nothing in the emit is trusted
beyond the id.

**A client-driven relay needs the client to actually hold the socket.** Two
things made the note-folder and project offers arrive only on the other side's
next reload, and both are the kind of failure that leaves no trace anywhere:

- `ObjectSharesSection` read the socket from a React context whose provider was
  never mounted, so `relayCrossTeamRequest` was handed `null` for the feature's
  whole life and returned immediately. It is a required prop now, threaded from
  the two surfaces that render it, and the context is deleted. Mounting that
  provider would have been the worse fix: it called `io()` itself, with no
  `userId` / `teamId` query string, and genos-sockets joins its rooms from those
  — a second connection in no room at all.
- the receiving side never repainted. `useInboxManagement` reads IDB once on
  mount, and `App`'s post-refresh re-pull (`onIDBRefreshed`) listed chats,
  members, activity and tasks but not the inbox. So a request that landed in a
  background refresh sat in IndexedDB unrendered until the next page load —
  which, with the missing relay above, is why a request took **two** reloads to
  appear, and why any inbox request that arrives while a tab is idle was one
  reload late.

Live delivery still depends on the requester's socket being up at that moment;
the row and the push do not. Anything stronger means moving the create into
genos-sockets (how types 1-4 work) — worth it only if this proves unreliable in
practice.

## Finding it afterwards

The feature could share three kinds of object and show the receiving team none
of them. Worth stating plainly, because every list in this product is written
the same way and each one was wrong here for the same reason: **it filtered on
the team that owns the object.** A shared project was reachable only by
noticing the host company in the team switcher and changing teams — a surface
nobody was told about, and the wrong place to look anyway, since people read
their own sidebar.

So each list now answers "mine, plus what was shared with me", and the shared
rows say whose they are:

| List | Widened in | Labelled with |
| --- | --- | --- |
| Projects | `ProjectsView.get` | `isExternal`, `hostTeamId`, `hostTeamName` |
| Chats | `ChannelListView.get` | `isExternal`, `teamId`, `hostTeamName` |
| Team Notes folders | `TeamNoteFolderView.get` (`_external_folders`) | `isExternal`, `hostTeamId`, `hostTeamName` |
| Team Notes notes | `TeamNoteMetaView.get` | grouped per owning team |

One function decides what is in play: `external_objects_for_member(object_type,
guest_team_id, user_id)` returns the objects the **person** participates in
through an active grant to that team. Per-person, not per-team: the grant names
team B, but a colleague of the accepter who was never admitted must still see
nothing, and every test in `test_external_discovery.py` says so twice.

Three properties to preserve if you touch this:

- **The widening is a union with the caller's own memberships, never a relaxed
  tenant filter.** Nothing here reads "any object of a connected team".
- **A shared note folder is re-rooted** (`parentFolderId: None`) because its
  real parent is a folder the caller cannot see; its descendants keep their real
  parents, so the subtree renders normally underneath.
- **The host's own row is not labelled as somebody else's.** Both sides of a
  share are `isExternal`; `hostTeamName` is emitted only when the owning team is
  not the team being viewed (`viewer_team_id` in the channel serializer's
  context). Without that the "shared by" badge appears on the owner's own chat.

### The team in the request is not the team that owns the thing

This is the bug class the whole phase kept producing, and it produced it twice
more after Phase 5. Every v2 endpoint takes a `team_id` and most use it twice:
as authorization ("is the caller in this team") and as a **filter**
(`.filter(team=team_id, project=…)`). The authorization half is per-object and
still answers correctly. The filter half silently matches zero rows when the
object belongs to the host, so the symptom is never a 403 — it is an empty task
list, a 404 on a note that plainly exists, and a 400 from whatever the client
tried next with half-loaded state. Guests could open a shared project and find
it empty.

Two layers fix it, and the difference between them matters:

- **Per-handler, where the owning team is genuinely ambiguous.**
  `_resolve_folder(folder_id, viewing_team_id, user_id)` in
  `team_note_folder_views.py` resolves by id, takes the owning team from the
  folder, confirms reach (own team, or inside a subtree shared with the team
  being viewed) and reports anything else as **missing**.
  `PersonalNoteMasterView.post` and the folder POST derive it the same way,
  from the parent folder.
- **Once, for everything else.** `align_team_to_object`
  (`origin/views/utils/foreign_team_scope.py`), called from
  `AuthenticatedAPIView.initial`, rewrites `team_id` to the team that owns the
  object a request names — project, task, folder or note, in the query string
  or the body, under either the `team_id`/`project_id` or the older
  `team`/`project` spelling. Fixing that filter at each of the ~110 call sites
  would be a hundred chances to miss one, and the misses are invisible in
  review because the wrong version looks exactly like the right one.

The rewrite is a **substitution, never a grant**:

- It happens only if the caller passes the object's OWN access check
  (`is_project_member`, `can_access_task`, `get_folder_role`,
  `get_effective_role`). A stranger who guesses an id changes nothing about
  their request and gets the same nothing as before.
- No view's authorization is relaxed. Views that ask "is the caller a member of
  `team_id`" are now asked about the owning team, so a guest is refused the
  host's administrative endpoints exactly as they are when switched into the
  host's shell. That shell is the behaviour this collapses onto — already
  shipped, already tested.
- `/team/share*` and `/team/connection*` are exempt: there `team_id` means the
  OTHER team, and rewriting it would invert the call.
- A write lands under the host too, which is the point:
  `test_a_task_the_guest_creates_is_filed_under_the_host_team`. Filed under the
  guest's team it would sit in the host's project, visible to neither side.

Cost is one indexed lookup per request that carries both a `team_id` and an
object id, cached per object for five minutes. `test_gettask_query_count_stays_collapsed`
budgets it explicitly.

If you add a handler that writes to something shareable, you still may not
assume the request's team owns it — the alignment covers the parameters listed
above and nothing else.

## Per-surface notes

### Chat — `is_external` channels

`Channel.is_external` marks the chat; `Channel.team` stays required and is the
**host** team (nullable would break `Activity.team` stamping and search
coherence). External channels are forced to `kind=GM` and `is_private=True`,
and cannot be made public afterwards while a share is outstanding.

One gate widened, and the shape of the widening is the security boundary:
`_channel_admissible` in `origin/views/chat/channel_views.py` is deliberately
**stricter** than `is_team_participant`. Membership must be bound to *this*
channel by an active grant, or one share would quietly become access to every
group chat the host owns.

A channel can carry several grants at once — that is how a chat spans more than
two organizations, with each guest team administering only its own side.

### Tasks — shared projects

A grant with `object_type=project` writes `ProjectMembers` rows with
`member_role="guest"` — **always guest, whatever the ceiling says**, because
`editor` on a project confers member management and an outsider who could add
people to the host's project would defeat the grant. Reading the tasks comes
from `can_access_task`, which asks only about membership; writing also asks the
share's ceiling (below).

**Team-wide task lists have to reach a shared project.** `member_project_ids`
answers only for projects filed under the team being viewed, which is right
until another team shares one: the guest's `ProjectMembers` row is written
against the HOST team. Every list scoped that way — the dashboard's capacity
roll-up, the task-meta tree, assigned-task counts, team task search — returned
nothing for exactly the work the person was invited to do, while the project's
own task list was full. `reachable_project_ids` (`scope_guards`) unions the two
and the `team=` clause beside it is dropped: every id it returns is either filed
under the viewed team or is an object the caller holds a participation row on.

The client half of that bug outlived the server half — twice. `syncWithCheckpoint`
stores a watermark meaning "I hold everything up to here", so a full load that
returned nothing — which is what a guest got before the above — left a watermark
with no rows behind it, and every later sync asked only for changes since. The
task table, board and dashboard stayed empty for good while the single-task
preview beside them worked, because it reads a different store.

The first repair tested for an EMPTY store, which is the same mistake one level
in: a guest who had created a single task of their own in the shared project had
a store that was not empty and still held nothing the project already contained.
An unchanged row is never mentioned in a delta, so nothing in any later answer
can reveal the gap — and the visible symptom was arbitrary in a way that reads
as three unrelated bugs. Milestone progress counted no children, the dashboard
showed zeros, and a CLOSED milestone's tasks were missing from the table and
board while the same tasks opened fine from the milestone preview beside them,
because everything that worked came from a live endpoint and everything that
didn't came from this store. Closed milestones looked singled out only because
old work is exactly what predates a share.

So the server states the target and the client checks it:
`GetProjectTasksView` puts `totalCount` — how many rows the caller should hold
for the project — on every incremental answer (a full answer is its own count),
and `loadProjectTasks` forgets the watermark and re-asks in full when it holds
fewer. Also, `loadTeamTasks` — which clears the shared `taskMeta` store —
forgets every `tasks:*` watermark with it. Whoever empties a store owes that
call, and whoever hands out a watermark owes a way to check it.

Nothing else changed for tasks, comments, attachments, activity, task notes,
milestones or sprints. `JoinProjectView` still refuses non-members and **stays
that way**: external additions go only through the grant path. It now also
requires the CALLER to be a member of the project's owning team — an external
participant is a project member, so membership of the project alone would have
let them add the host's own people once accepting started admitting them. Task
dependencies stay same-team.

`ProjectMasterView.get` returns the owning `teamId`, so the profile modal can
tell "my project" from "a project shared with me" and withhold the host-only
controls (offer onward, add members directly) rather than showing controls the
server refuses. The guest's way to staff their side is the same one panel down.

The one real gap Phase 3 closed was **discovery**: the project list was gated on
team membership, so someone admitted to a host project could open it by id and
never see it. It is now *narrowed* for outsiders rather than refused — and the
narrowing is the part that matters, because the unnarrowed list is the "find a
project to ask to join" surface and must stay members-only. Shared projects also
appear in the guest team's own list; see **Finding it afterwards**.

A project's **PM chat** has to reach its guests too, and `ChannelListView`
narrowed by owning team so it did not. That was not a missing conversation: a
project carries no image of its own, so the client reads its avatar off the PM
channel (`chatType 3` matched by `project.projectId`) and reaches the project
profile through it. Without the row a shared project rendered with no icon in
the task-table header and the sidebar, and had no route into its settings at
all. The list now also admits `kind=PM` channels whose project is shared with
the viewing team, and `hostTeamName` keys on "the owning team is not the team
being viewed" rather than on `is_external` — a shared project's PM chat is an
ordinary internal channel of the host that appears in a guest's sidebar for the
same reason an external GM does.

### People from another team

Everything that draws a person — an avatar, a member row, an assignee cell, a
mention, the profile modal — resolves through the one roster the client caches
from `GET /api/v2/team/getTeamMembers/`. Anyone missing from it renders as a
blank circle with no name, no email and no online state, so cross-team
collaborators rendered that way **on both sides**: the roster was one team's
membership rows, and by definition they are in the other team's.

So the roster answers for them too. `external_people_for_member`
(`scope_guards`) returns the other teams' people this caller shares work with,
and `_external_people_rows` (`team_views`) shapes them exactly like a member
row plus `isExternal`, `homeTeamId`, `homeTeamName`, `homeTeamImgPath`. Three
properties are load-bearing:

- **Co-participation on a specific object is the unit** — the same rule that
  decides access. Never "everyone in a team that holds a grant": a colleague of
  an admitted person has no access and is nobody here, and neither does sharing
  one project put the other company in every desk's directory.
- **It answers in both directions from one function.** The client asks the same
  question either way and caches one roster per team, so two helpers meant one
  side of every shared chat rendered with names and the other with blanks.
- **`teamId` stays the team being asked about**, because that is the roster the
  row belongs to and the key the client reads it by. The person's real team
  travels beside it in `homeTeam*`. Conflating the two makes another company's
  staff read as your own colleague.

`memberRole` is `guest`: there is no membership row to read a role from.

**Recognizing someone is not admitting them.** Every "add a member" picker
filters `isExternal` out through `ownTeamOnly` (`utils/teamRoster.ts`) — chat
create and add-members, project create, note folder members, note sharing —
because access across teams comes from a share and the participants the other
team admits, and the server refuses anything else. Lists that merely NAME
people (mentions, assignees, filters, search) must **not** filter, or the blank
row comes back.

That includes the **guest side's own admit picker**, which reaches the roster
through `fetchOwnTeamRoster` rather than the cached one. The filter lives inside
that function, which is the only thing that makes its name true: it calls
`getTeamMembers`, and that endpoint returns the people you share work with as
well. So the picker had begun listing the HOST team's members as people the
guest's manager could admit — an action the server refuses, offered in the one
place whose whole subject is who may be let in.

**One picker for all of them.** `components/ui/PersonPicker.tsx` — type to
filter, one pick at a time, self first, avatar beside "Name - email", the same
shape as a task's assignee and reporter fields. Both roster surfaces here used
to render every candidate as a row of buttons (the folder's behind a search box
that showed nothing until typed at), which is fine for four colleagues and
unusable for forty. It avatars through `UserAvatar`/context rather than
`AvatarWithStatus` + four hooks, which is what lets a modal with none of that
plumbing use it.

**The marks.** One `ExternalChip` (`components/ui/misc/ExternalChip.tsx`) is
used by the chat sidebar row, the three pane headers (via `ExternalChatChip`,
which reads the flag off the chat's list row because `ChatProps` carries none),
the GM profile header, the shared note folder and the profile modal — the same
mark has to be recognizable as the same mark, or a reader learns four badges
and checks none. `UserAvatar` badges an external person's face with their team's
icon, top-left, because bottom-right is presence.

The GM profile **re-reads its member list every time it opens**. `syncChannel`
fetches a channel's roster once and never again while the cache holds anything,
trusting live `channel.member_added` events — which only reach people already in
the channel when they fired. For a chat shared afterwards that is every guest,
so the owning team opened the profile and saw their own side and nobody else.

**Presence crosses the boundary too.** `genos-sockets` broadcasts a heartbeat
into a room per team and used to ask `team/getMyTeams/` who that is — the teams
a person can switch into, which stops at the team boundary, so anyone reached
through a share was in no room the other side listens to and rendered
permanently offline to the people they are in a chat with.
`GET /api/v2/user/presence/teams/` (`PresenceAudienceView` →
`presence_team_ids_for_user`) answers the wider question: own teams, host teams
they participate in, and guest teams they share an object with. The socket layer
falls back to the old question if it fails, because presence inside your own
team is the part people notice. `user_id` rides in the query only because that
service's HTTP cache keys on the query string; Django checks it against the
token and refuses anyone else's, which is also what stops that cache being
poisoned with a chosen key.

The room is the coarsest part of this: a socket room is per team, so a status
published into a guest team's room is delivered to everyone in it, not only the
people on the shared object. Nothing renders from it — a person the roster does
not carry is not written into it (see the heartbeat rule below), so they appear
in no directory or picker — but the payload (name, email, avatar) is on the wire
inside a team the two organizations deliberately connected. Narrowing it further
needs per-object rooms, which the socket layer does not have; do not "fix" it by
widening the roster to match.

Two client-cache rules fall out of this, both of which had already broken:

- **A heartbeat must not refile a roster row.** It carries the sender's
  `myself`, so its `teamId` is whichever team that person is looking at.
  Written over the stored row (keyed by `userId`, indexed by `teamId`) it drops
  an external person out of the roster they were read from, taking `isExternal`
  and `homeTeam*` with them. `users.handlers` keeps the stored identity and
  takes only status from the payload.
- **A watermark must not outlive the rows it vouches for.** See **Tasks**.

### Notes — shared folders

A grant with `object_type=note_folder` requires a **team-scope folder that is
explicitly private**:

- A *public* team folder resolves to "every member of the host team gets editor"
  and emits a `team:<id>` search sentinel. Neither ever covers outsiders, so it
  is not a leak — but it makes the folder's ACL mean two things at once.
- *Inherited* visibility (`NULL`) is refused for a sharper reason: an ancestor
  the host was not looking at could flip it, silently changing what was shared.

A shared folder cannot then be made public or inheriting
(`externally_shared` blocks it, counting pending offers).

That requirement is the server's, and the folder-creation dialog now carries it
so the user never has to know it. "Who can access this folder" offers a third
answer beside the team and an invite list — **share with another organization**,
shown only when the team has a live connection — which picks the connected teams
inline, resolves to `private`, and offers the folder to each of them on create
(`ModalTeamFolderName` → `NoteSidebar`'s submit → `offerExternalShare` +
`relayCrossTeamRequest`). Group chats have asked outright since they learned to
be external; a folder made you deduce that "only people I invite" was the
restriction sharing needs, then find the sharing panel afterwards, which is a
feature only its author can find. Refuses to submit with no team picked: that
would silently narrow the folder and share it with nobody.

Folder **administration** — renaming, re-parenting, re-scoping, and the folder's
own member roster — is host-members-only (`_require_host_member`). An external
editor is an editor of the *notes*, which is the point of the share; without this
guard the ordinary invite path would have let an outsider add and evict the
host's own people in the host's folder. Symmetrically, `_grant_members` stays
closed to external people: the host consents to the team and the object, never
to the individuals.

Two deliberate exceptions, both about the guest's OWN work inside the share,
since "you may write notes here but not group them" was parity the feature
claimed and did not have:

- **Subfolders.** An editor-ceiling guest may create them (the folder POST
  authorizes a subfolder by the role on its **parent**, and files it under the
  parent's team). Their subfolder is forced to inherit and grants nobody:
  `visibility="public"` would hand every member of a company they do not work
  for a folder inside the share, and an explicit roster would re-share the
  host's data onward.
- **Renaming and deleting that subfolder.** DELETE is owner-gated rather than
  team-gated, and still refuses when anyone else's content is inside, so it only
  ever removes their own work. Rename goes through `_guest_may_rename`, which
  allows a **name-only** payload on a folder they own that is not itself the
  shared root — moving it would drag the host's content out of the share, and
  re-scoping is refused everywhere else here.

Notes under shared-project tasks already work, from the project grant.

**Where the guest sees it.** Under **Shared Notes**, not Team Notes — the same
place a note a colleague shared with you appears, because it is the same
sentence with a bigger noun. The host keeps seeing it in their own Team Notes;
from their side nothing was shared *in*. `splitFoldersByOwnership`
(`features/notes/team-notes/utils/guestFolders.ts`) splits the forest by
`isExternal`, and both sections render the same `TeamNoteFolderTree`, since a
lent folder is still a team folder in every mechanical sense.

Its notes stay **bucket 8** (team) even though their rows hang under the bucket-4
section. The bucket is not decoration: the tab, the deep-link reveal in
`useNoteManagement` (which expands note ancestors under `8-<id>` and the
containing folder chain) and the delete path all key on it, so relabelling these
notes bucket 4 to match the section would leave a note opened from a link
sitting inside a tree that never unfolds. What that costs is the section
highlight, which can no longer be read off the open note's bucket — hence the
`isSelected` override on `NoteTypeSection`: Shared Notes claims it when the open
team note is inside a lent folder (`isInGuestFolder`, walked up the chain
because only the lent folder itself carries the mark), and Team Notes yields it.
Without that, opening a shared folder's note unfolded and lit up a section its
row is not in.

The **tag filter stays with its chips**, which are in Team Notes: the visible
set is passed per section and the chip row is built from our own folders only.
Applied across both, a chip would empty the list beneath it and simultaneously
add or remove a folder from another section.

### Search and Genos

Two questions, and both were being asked slightly wrong before Phase 5.

**Entry.** `participates_in_team` (`scope_guards`) is the single gate for search,
a Genos ask, and MCP tool context. Three ways in: a member, a project guest, and
someone a grant admitted to a single chat or note folder. That third kind holds
no `ProjectMembers` row, so the older "member or guest" gate refused a person
search on the very chat they had just been invited to. The gate only decides
whether the request is nonsense; each surface re-filters by per-object ACL
underneath.

**The sentinel.** `_may_match_team_sentinel` in
`origin/search_engine/search.py` decides whether a searcher may match the
`team:<id>` ACL sentinel, and asks about **membership** — the property the
sentinel actually stands for. It used to ask "is this a guest", which is a
`ProjectMembers` lookup and therefore *false* for a chat-only or folder-only
participant, who would have been handed the sentinel and with it every public
Team Notes folder in a company they do not work for. The verdict is memoised for
30 seconds, and fails closed.

The agent's roster tool narrows the same way: a non-member sees only the people
they actually share an object with (`guest_visible_user_ids |
external_visible_user_ids`). Prose is not a smaller leak than JSON.

`assign_task` accepts an assignee who is a team member **or** already in the
task's ACL. Membership alone was stricter than the REST path and refused the
external collaborator the project was shared with — the tool could name them and
not assign them anything.

### Switching into a host team

`GetMyTeamsView` synthesizes a team shell with a narrowed roster for outsiders,
and now includes host teams reached through a chat or folder grant
(`host_team_ids_for_user`) — not only project guests. Each team carries
`isGuest`, and the client needs it: a narrowed roster is otherwise
indistinguishable from a small team, and every member-only affordance rendered
there offers an action the server refuses.

`isGuest` is decided **after** ownership. `TeamMaster.owner` is the source of
truth for ownership and the membership row is optional, so a team owner without
one fell into the guest-shell branch and was marked a guest of their own team —
which, downstream, also meant `host_team_ids_for_user` withheld the grants their
own team had been offered. Both now union owned teams into the member set before
anything is classified as a shell. The switcher labels those teams, the
switch skips the `/team/join/` call that re-affirms a membership row, and Leave
Team, create-project, join-project and new-team-folder are hidden.

This is now the **secondary** way in, kept because it is the host's-eye view of
the same objects. The primary way is the guest's own lists (**Finding it
afterwards**), so no flow may depend on somebody discovering the team switcher.
The team-profile header of a host team reached this way is chipped **Owner** —
naming what the team is, rather than the reader's standing in it.

## View only is enforced on every write

The rows that carry access cannot say "read only" for a project (the guest role)
or a chat (`member` is the ordinary posting role), so writes ask
`origin/services/share_roles.py` (MIP-2571). Note folders need none of it: their
rows carry a viewer role the note ACL reads.

A person is View only on a project or chat when a team of theirs holds an active
`viewer` grant on it, no team of theirs holds an `editor` grant on it, and they
are neither of the owning team nor the object's owner. A project chat follows the
project's grant. Someone the host also invited directly is View only too: the
rows cannot be told apart.

- The archived read-only guards (`services/archive.py`) call it, so a path that
  refuses an archived project or chat refuses View only (403,
  `code: view_only_share`), including the MCP gate, the agent tools and the
  collab access check (the editor opens read-only).
- Paths without an archive guard call `view_only_*_response` themselves.
- Reads, the person's own state (read markers, chat-list pins, flags, reminders,
  favorites), leaving, erasing their own content and a guest manager's own roster
  stay open.
- A new write handler fails `tests/test_view_only_share_inventory.py` until
  someone decides what View only means for it.

## Invariants — do not trade these away

0. **A list may widen per PERSON, never per team.** "Objects of a team we are
   connected to" is not a query this product asks.
1. **Never put `team_id` in the JWT.** It stays request-supplied and
   membership-checked.
2. **Never add a fourth `member_role` to `TeamMembers`.** §4.1 rejected exactly
   that: it converts fail-closed gates into grants.
3. **Grants are new; enforcement is existing.**
4. **Revocation deletes rows.** Never rely on a membership re-check.
5. **Approve the relationship and the object, never the person.** A third
   approval step anywhere is a design regression.
6. **404, not 403**, for anything that would confirm existence.
7. **No plan inheritance** — `get_effective_tier` walks `TeamMembers`, so
   external members keep their own tier. Creations and AI asks charge the acting
   user, not the host team.
8. **Naming a person is not admitting them.** The roster names everyone you
   share an object with, so that they render at all; every "add a member"
   picker filters them out. A picker that offers an outsider is offering an
   action the server refuses.

## Tests

`origin/tests/cross_team_fixtures.py` provides `CrossTeamTestCase`: three teams
(host, guest, stranger) with owner/editor/viewer each, plus helpers to reach an
accepted grant on a chat, project or folder.

| File | Covers |
| --- | --- |
| `test_team_connection.py` | connection lifecycle, who may answer, revoke cascade |
| `test_external_grants.py` | delegation bounds, ceiling clamp, both cascades |
| `test_external_chat.py` | external GM creation, forced privacy, roster admin |
| `test_external_project.py` | guest rows, task reach, discovery narrowing |
| `test_external_notes.py` | shareability rails, post-grant rails, folder admin |
| `test_external_search.py` | entry gates, the sentinel, roster tool, assignment |
| `test_cross_team_notices.py` | renderable bodies, every path notifies, relay standing |
| `test_external_discovery.py` | accept admits the accepter, shared objects in the guest's own lists, guest writes and subfolder lifecycle inside a share |
| `test_external_workspace.py` | working in a share from the guest's OWN team: task and note reads, a guest's write filed under the host, the shared project's PM chat, editor-by-default and raising the ceiling |
| `test_external_people.py` | the other teams' people in both rosters and marked with their own team, a shared project's tasks in every team-wide list, the heartbeat audience |

genos-sockets covers the relay in `tests/test_cross_team_notice.py` and the
heartbeat audience (including its fallback) in `tests/test_socketio_events.py`.
On the frontend: `InboxBubbleCrossTeam.test.tsx` (the request card),
`ObjectSharesPanel.test.tsx` (both team names, the ceiling toggle and who may
turn it), `ConnectedTeamsPanel.test.tsx` (Owner/Guest chip, owner-only
disconnect), `crossTeamUserDirectory.test.tsx` (people from another team
resolving, and never displacing the roster),
`externalPeopleMarks.test.tsx` (the team badge, the chip on an open chat, and
outsiders kept out of add-member pickers),
`db/presenceKeepsRosterIdentity.test.ts` (a heartbeat may not refile a roster
row), `db/staleTaskCheckpoint.test.ts` (a watermark may not outlive its rows,
including when the store is short rather than empty),
`teamFolderExternalOption.test.tsx` (creating a folder for another organization
resolves to private, and refuses to share with nobody),
`personPicker.test.tsx` (the add-a-person autocomplete, and the guest's own
roster call leaving the host team's people out) and
`guestFoldersInSharedNotes.test.tsx` (a lent folder and its subfolders read as
theirs, and which section claims the highlight for a note inside one).

Every surface carries the same **negative** battery: unconnected team denied,
pending grant denied, revoked grant denied, and a member of a connected team who
was never admitted denied. Delegation has its own: a guest viewer cannot admit
anyone, a guest manager cannot admit a non-member of their own team, cannot
exceed the ceiling, *can* admit long after approval with no host action, and a
member who leaves the guest team loses access.

Run: `docker compose exec -T api python manage.py test origin.tests --settings=apis.settings_test`
