# Inbox: read state, counts and live sync (MIP-1627)

**Status:** built 2026-11-16 across genos-sockets, genos-api and genos-frontend. The three PRs
merge in that order; the api push is best-effort, so the order only decides when it starts
working, never whether anything breaks.

## What the member gets

- An unread **dot** and a **Mark as read / Mark as unread** button on every Activities card
  (types 0 notice, 6 Genos digest, 9 reminder, 10 Genos report). A request has neither: it is read
  by answering it.
- **Mark all as read** in the header, shown on the Activities tab only. It never touches a request:
  "read" must not make a pending approval look dealt with.
- An activity is marked read by itself once its card has been **on screen for 2 seconds**
  (`reportReadScheduler`, unchanged, now for every activity type). The digest is included on purpose.
- A card the member marked **unread by hand is held** (`readHold`, localStorage, newest 500 per
  browser): looking at it does not undo the choice, even after a reload. Reading it by hand, or
  Mark all as read, releases it. The hold is per device. Another device has no such memory and the
  server has no column for it, so an unread card held here can still be read-on-view elsewhere.
- Each tab shows its **own** unread count (Requests with the accent colour, Activities plain). The
  sidebar, the bottom bar and the app icon show the **total**.
- A new item, or a read flag flipped on another device, appears **live** without Sync, refocus or
  reload.

## The "Unread" filter (MIP-2597)

The Inbox header carries the chat list's **Unread** chip (`UnreadFilterChip`, one component for
both). It filters whichever tab is open.

- **Off by default.** The choice lasts for the tab session (`sessionStorage`), like the chat
  list's filter, which is not remembered across reloads at all.
- **Unread means the badge's rule**, `isRead === false`: an unread activity, or a request still
  waiting (answering it marks it read).
- **Nothing vanishes under the reader.** An item that was unread at any point since the list was
  opened stays until the list is opened again: switching tab, leaving the Inbox, the filter off and
  on, or a reload. The Sync button does not clear it. The card the route points at is shown too.
- A new unread item appears as usual, under the same scroll rule as the unfiltered list.
- Nothing to show: "No unread items", with **Show all**.

## The rules, in one place

| Thing | Rule | Where |
| --- | --- | --- |
| Activity vs request | `item_type in {0, 6, 9, 10}` is an activity | api `ACTIVITY_INBOX_ITEM_TYPES`, frontend `ACTIVITY_ITEM_TYPES`: change both together |
| Sidebar / bottom bar / app icon | unread requests **plus** unread activities | frontend `useInboxManagement`, api `services/unread_badge._unread_inbox` |
| Requests tab count | unread requests only | `unReadRequestCount` |
| Activities tab count | unread activities only | `unReadActivityCount` |
| Read on view | activity, unread, not held, on screen 2 s | `useMarkReadOnView` |
| Mark all | activities up to the newest id this device holds | `POST /api/v2/inbox/mark-read/` |

The server's push badge used to count requests only, "because the two must count the same things or
the icon jumps every time the app opens or closes" (`unread_badge` module docstring). It moved with
the app: both now count requests and unread activities.

## API

`POST /api/v2/inbox/mark-read/` `{team_id, scope: "activities", up_to_item_id}` → `{updated: n}`.

- Only the **caller's own** rows in that **team**, only Activities, only unread and not deleted.
- `up_to_item_id` is the newest activity the client had when the button was pressed, so a row that
  arrived since, and was never on screen, stays unread. `item_id` is an auto-increment key; two
  rows committed out of order can in theory slip under the ceiling, which would mark one unseen
  item read. Accepted.
- `QuerySet.update()` does not run `auto_now`, so the view sets `ts_updated_at` itself. The other
  devices' delta sync (`?since=`) is bounded by that column; without it they would never see the
  change.
- Marking **unread** needs no endpoint: `PUT /api/v2/inbox/` has always taken `is_read` and
  `bool(False)` is `False`. It is now pinned by a test.
- A non-member gets 404 (`_require_team`); `route_access` registers the view as `checked("is_team_member")`.

## Live sync

```
genos-api: InboxItems.save()          ← post_save receiver (origin/signals/inbox_signals.py)
           mark-read bulk update()    ← explicit call (update() sends no signal)
   └─ realtime_push.push_inbox_changed(user, team)   after commit, best-effort, signed
        └─ POST genos-sockets /internal/broadcast/inbox  {userId, teamId?}
             └─ emit "inbox.changed" {teamId} to  user:<id>  on /v3
                  └─ socketRouter → requestInboxResync("server")
                       └─ useInboxResync: the checkpointed `?since=` delta sync, then repaint
```

- **Facts only.** The event carries a user and a team, never a row: an Inbox row can hold a
  request's text, a digest or a report, and the internal route must not be a way to put content in
  front of a person. The app re-reads with its own token.
- Every writer is covered because they all go through `.create()` / `.save()`: the crons (digest,
  reminders, reports), the MCP / agent writes, the join and note-access requests, the sockets
  service's own `PUT /inbox/`. A writer that uses `bulk_create` or `update()` must call
  `push_inbox_changed` itself.
- The member's **own** tab also receives the event for a row it just wrote, and runs one extra
  delta sync. That is a harmless read, not a loop: a sync writes nothing back to the server.
- Syncs coalesce: `useInboxResync` runs one cycle at a time and queues one more if asked during it,
  so a burst of events costs at most two syncs.
- The older callers (`reminder-sweep`, `push`, `agent-write`, `schedule-run`, `manual`, `focus`)
  stay. They cover a socket that was down, a server that predates this, and the Sync button.
  `chat/message-reminders.md` says genos-sockets "has no HTTP ingress"; that was true when it was
  written and stopped being true with MIP-1356 (task comments) and MIP-1432 (activities).

## Existing rows (migration 0247)

Before this, **nothing marked a notice, digest or reminder read**, so every member's backlog is
unread on the server (one account: 92 digests, 17 reminders, 12 notices). Counted as they stand the
icon would open on "121". Migration `0247_inbox_activities_read_backfill` marks every activity that
exists at deploy as read and bumps `ts_updated_at` so open apps pick the change up. It is not
reversible: which of those were really unread is not recoverable, and none was ever counted.

## Not built / known limits

- The hold for "unread by hand" is per browser (see above). A server-side "keep unread" flag would
  make it follow the member.
- Requests have no mark-as-unread. Answering is how a request leaves the count.
- The `inbox.changed` event is not filtered by team on the client: a member on team A is synced
  when team B's inbox changes. It is one coalesced delta request.
