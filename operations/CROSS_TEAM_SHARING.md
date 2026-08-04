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
2. Grant the object.    A offers project X to B → B accepts.       Once per object.
   ────────────────────────────────────────────────────────────────────────────
3. Roster.              B's owner/editors add and remove B's OWN people,
                        any time, with no request back to A.       Repeatedly.
```

Step 3 is the point of the design. A share between two organizations that
needed a signature per head would not be used, and by step 3 the host has
already consented to the thing that matters: which team, which object, up to
which role.

No new role was added. `MANAGER_ROLES = (OWNER, EDITOR)` in
`origin/services/member_roles.py` already means "may administer", and
`can_manage(resolve_team_role(guest_team, actor))` is the whole check. It reads
identically for chats, projects and folders.

Three bounds are what make one-time consent sound rather than sloppy:

1. **Only members of the guest team may be admitted** — re-checked against live
   membership on every add, so a grant cannot be re-shared onward to a third
   organization.
2. **`role_ceiling` clamps** (`viewer` or `editor`). The guest team chooses
   within what the host allowed. Lowering a ceiling later does not retroactively
   demote people already admitted — the host's blunt instrument is revoke.
3. **Either side may revoke, and revoking deletes rows.**

The host keeps a **veto, not a pen**: it may remove one individual participant
(so ejecting a person is not the same as ending the share) but may never add the
other organization's people. That asymmetry is `add_external_participants` being
guest-managers-only while `remove_external_participants` accepts either side.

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
| Grants + delegated roster + cascades | `origin/services/external_grants.py` |
| Membership predicates | `origin/views/utils/scope_guards.py` |
| Endpoints | `origin/views/common/team_connection_views.py` |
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
```

Authorization lives in the **services**, not the views. The views resolve ids,
translate error codes and shape payloads; every "may you" question is answered
one layer down, where a new endpoint cannot forget it. Error codes map to status
the usual way — 404 for anything that must not confirm existence
(`not_found`, `not_owned`, `bad_object`, `team_unavailable`), 403 only for
`not_a_manager`, where the caller has already proved they belong.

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

`canAdmit` is computed **server-side** (`visible_shares_for_object`) so the
"only that guest team's managers may add people" rule has one definition.

### genos-sockets, genos-collab

Rooms, message delivery and document access are **unchanged**: rooms are
`channel:{kind}:{id}`, authorization is membership from Django, and genos-collab
authorizes every document open against `collab/access/check/` and fails closed.

The one addition is the relay described in **How the other side finds out**:
`socketio_events/cross_team_notice_handlers.py`, event `cross_team_request_notice`.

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
people to the host's project would defeat the grant. Read and write on the tasks
comes from `can_access_task`, which asks only about membership.

Nothing else changed for tasks, comments, attachments, activity, task notes,
milestones or sprints. `JoinProjectView` still refuses non-members and **stays
that way**: external additions go only through the grant path. Task
dependencies stay same-team.

The one real gap Phase 3 closed was **discovery**: the project list was gated on
team membership, so someone admitted to a host project could open it by id and
never see it. It is now *narrowed* for outsiders rather than refused — and the
narrowing is the part that matters, because the unnarrowed list is the "find a
project to ask to join" surface and must stay members-only.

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

Folder **administration** — renaming, re-parenting, re-scoping, and the folder's
own member roster — is host-members-only (`_require_host_member`). An external
editor is an editor of the *notes*, which is the point of the share; without this
guard the ordinary invite path would have let an outsider add and evict the
host's own people in the host's folder. Symmetrically, `_grant_members` stays
closed to external people: the host consents to the team and the object, never
to the individuals.

Notes under shared-project tasks already work, from the project grant.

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
there offers an action the server refuses. The switcher labels those teams, the
switch skips the `/team/join/` call that re-affirms a membership row, and Leave
Team, create-project, join-project and new-team-folder are hidden.

## Invariants — do not trade these away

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

genos-sockets covers the relay in `tests/test_cross_team_notice.py`; the
frontend covers the inbox card in `src/__tests__/InboxBubbleCrossTeam.test.tsx`.

Every surface carries the same **negative** battery: unconnected team denied,
pending grant denied, revoked grant denied, and a member of a connected team who
was never admitted denied. Delegation has its own: a guest viewer cannot admit
anyone, a guest manager cannot admit a non-member of their own team, cannot
exceed the ceiling, *can* admit long after approval with no host action, and a
member who leaves the guest team loses access.

Run: `docker compose exec -T api python manage.py test origin.tests --settings=apis.settings_test`
