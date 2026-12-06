# Message reminders — "remind me about this in 3 hours"

Status: **shipped**. Any chat or thread message can be given a time; when
that time comes the message is handed back to the user as a Web Push
notification and an Inbox → Activities card.

To-do rows have the same feature, built on the machinery described here —
[`todo-reminders.md`](todo-reminders.md) covers only what differs. Anything
below that talks about the cron, the time window, the push function or the
inbox type applies to both kinds.

## Why

Flagging a message ("Flag for later") is a bookmark you have to remember to
revisit. The flagged list only helps the user who goes and looks at it, so
a message flagged on Monday for "after the release" is found on Thursday,
if at all. A reminder is the same bookmark plus the one thing the bookmark
lacked: a time at which it comes back on its own.

## The three invariants

Reminders are deliberately not a separate object from flags. Each rule
below exists because the alternative is a reminder the user cannot trust.

1. **Setting a reminder flags the message.** When the nudge arrives, the
   thing it is about is already in the flagged list — which is where the
   user will look for it. Setting a reminder on a flag already marked done
   reopens that flag, since the reminder is about to hand it back.
2. **Finishing with the flag cancels the reminder.** Both ways of
   finishing — unflag and mark-done — retire any pending reminder. A nudge
   about something the user has already dealt with is the kind of noise
   that gets a feature switched off.
3. **Firing is idempotent.** The inbox item and the `fired_at` stamp are
   written in one transaction, and the stamp doubles as the claim, so
   overlapping cron ticks cannot deliver twice and a crashed tick
   redelivers rather than loses.

One pending reminder per message per user: "remind me in 1 hour" after
"remind me tomorrow" is a change of mind, not a second nudge. The
superseded row is cancelled rather than deleted, so what was asked for
survives.

## Who computes "tomorrow 9am"

**The browser**, always. Every preset resolves to an absolute instant
client-side and the server stores that instant; the server's only job is
to refuse instants it cannot honour (the past, beyond a year). The server
knows a user's timezone only as a best-effort capture that can be missing,
and a reminder that fires at the wrong 9am is worse than no reminder — the
browser is the only party that reliably knows which 9am was meant.

Presets: in 20 minutes, in 1 hour, in 3 hours, tomorrow morning (9am
local), next week (the coming Monday, 9am local — on a Monday that means
the following one). Plus a free `datetime-local` pick.

## Delivery

```
*/5 cron: manage.py message_reminder_tick --drain-seconds 240
  └─ one pass per minute inside the single run (CronCommand.drain_passes)
      → message_reminders.fire_due()
          for each pending reminder with remind_at <= now (oldest first):
            ├─ retire if moot (message deleted, or no active flag)
            ├─ claim: UPDATE ... SET fired_at WHERE fired_at IS NULL   ← the lock
            ├─ InboxItems(item_type=9)      → Inbox “Activities”
            └─ schedule_push_for_reminder() → Web Push (category message_reminder)
```

**Why a five-minute cron makes minutely passes.** Resolution has to be about a
minute — the whole promise is "at 3pm", and a reminder that arrives at 3:04 has
broken it — but Railway's cron floor *is* five minutes, and a `cronSchedule`
below it never fires at all rather than degrading. So the schedule sits on the
floor and the run drains: `drain_passes()` loops for `--drain-seconds`, taking a
fresh `now` each minute. 240 rather than 300 because Railway skips a scheduled
run whose predecessor is still alive, and a run that overlaps its own successor
would silently halve the rate. The full trap, including why a manual trigger
made the broken schedule look fixed, is
[`../operations/RAILWAY_DEPLOY.md`](../operations/RAILWAY_DEPLOY.md) §4.19.

⚠️ **Both halves of that delivery are the cron's work, so no cron means no
reminder — silently, and now for both kinds of reminder.** Setting one still
succeeds, the flag and the "reminder set for …" chip still appear, and then
nothing arrives: no push, no inbox card, no log line. **This has now failed
in production twice**, both times this way: first the feature shipped before
its Railway service existed, then the service existed with a `* * * * *`
schedule that — being under the cron floor — never fired. The second was even
quieter than the first, because a service *was* there to look at and it looked
healthy. Creating the service is
[`../operations/RAILWAY_DEPLOY.md`](../operations/RAILWAY_DEPLOY.md) §4.19;
`GET /api/v3/reminders/` warns when it sees pending rows more than 10
minutes past their time, which is the only alarm available while nothing is
firing them.

**Web Push for a reminder ignores presence.** Every other category skips
a recipient who has a visible tab, on the reasoning that an open app will
show them the event in-app. A reminder is the user's own appointment with
themselves, so it is delivered even to an active tab (`skip_visible=False`)
— being in the app when 3pm arrives is not a reason to withhold the 3pm
reminder.

A fired reminder lands in Inbox → **Activities**, not Requests: nothing is
awaiting a decision. The card is composed from `item_optionals` (sender,
chat, preview, deep link) rather than the stored English `{title, text}`
body, so it reads in the viewer's language, quotes the message, and offers
an "Open in …" chip that routes through the URL-link modal.

There is deliberately **no chat-sidebar activity row**: that feed is what
other people did to you.

### Live delivery — how a fired reminder reaches an already-open tab

Everything above is the server's half. It is not enough on its own, and the
reason is structural: **the inbox has exactly one live path, and a cron cannot
use it.** That path is a socket `"message"` event with `wsType: "inbox"` and
`alreadyExist === false`, and it is a *client relay* — Django returns the inbox
payload to the client whose request created the item, and that client emits it.
It therefore exists only for items one user's action created for another. A
reminder has no acting client. So the row the cron filed sat there unannounced
until something happened to re-read `GET /inbox/`, which in practice meant a
page reload. Both kinds of reminder shipped with that gap and it was reported
as a bug: "the push arrived, the inbox did not."

The clean fix — let the cron reach the sockets server — was not available when this was
written: genos-sockets had no HTTP ingress, no auth scheme to build one on, and no Redis
message queue to publish through. So the client closed the gap instead. **Update:** the ingress
and signed-request scheme exist since MIP-1356, and MIP-1627 uses them for the inbox (a server
`inbox.changed` push that triggers this same resync, reason `"server"`; see
`inbox-read-state.md`). The callers below stay as the fallback.
**Whoever has reason to believe the inbox just changed says so**, over a window
event (`inboxResyncEvent.ts`, same shape and same rationale as
`selfEchoEvent.ts` — the senders are a service singleton, a hook and a
service-worker message, none of which can reach React state). `useInboxResync`
answers by running the same checkpointed delta sync the wake refresh uses, then
repainting, then announcing anything new:

```
requestInboxResync(reason, deliveredTag?)          ← window event "inbox:resync"
  useInboxResync (mounted once, App.tsx)
    ├─ snapshot itemIds from IndexedDB (not React state — it may not have read yet)
    ├─ inboxChannel.request("loadInbox")           ← the `?since=` delta, not a full load
    ├─ setInboxItems(...)                          ← the repaint; ALL rows, however old
    └─ for each row that is new AND a reminder AND due within 30 min:
         notifyReminderDue()  →  manager.notify({ id: "<kind>:<reminder_id>", … })
```

**Two callers ask, and they are complementary rather than redundant.** The
reminder sweep timer (`reminderSweep.ts`) already existed to re-read the
pending set shortly after the soonest reminder's time; it now also asks for a
resync. It fires whether or not a push arrived, which is the entire point. The
other caller is a push *actually arriving*: `sw.js` forwards every push to every
tab as `{type: "push-received", tag, url}` and `pushBridge.ts` turns a
reminder-tagged one into a resync. That covers what no timer could — a reminder
set on another device after this tab loaded, which this tab has no pending row
for and therefore armed no timer against.

**The page announces the reminder itself, unconditionally.** This is the fix for
the other half of the reported bug — a phone that got its reminder while the
laptop got nothing — and the reasoning is worth keeping, because the obvious
alternative is wrong. A reminder is the one notification with no in-app channel:
every other category is routed from a socket event by `notificationRouter`,
which raises a toast when the tab is visible and an OS card when it is not.
A cron-filed item reaches that router never, so Web Push was the *only* channel,
and a device whose push subscription has quietly died is a device that gets
nothing at all. Two ways that happens with no event either side observes: the
server **prunes** an endpoint the push service rejects with 404/410, and a 403
(the push service refusing the signature after a VAPID key rotation) is not
pruned and simply fails forever. `getSubscription()` returns a healthy-looking
subscription in both cases, so the page cannot test for it — and must not
*assume* it works. Hence: reminders are deliberately **absent** from the
manager's `PUSH_COVERED_CATEGORIES`, exactly as `agent_run_done` is, so a
push-capable hidden tab still raises its own card.

**Which means two cards for one reminder — collapsed by a shared tag, not by
suppressing either side.** `NotificationManager.notify` passes `intent.id` as
the browser notification `tag`; the server pushes with
`tag=f"{kind}:{reminder.id}"`; `reminderIntentId()` reconstructs that exact
string from the row's optionals. Whichever card is second *replaces* the first
rather than stacking beside it. Those two formats are the entire de-duplication
mechanism and must stay byte-identical — `ReminderNotice.test.ts` asserts the
format for that reason. Per *reminder*, not per message or per to-do: two
reminders about the same subject are two separate moments.

One refinement on top: when the resync was triggered by a push that already
showed a card, the request carries that `deliveredTag` and the page skips its
own notification for it while still syncing and repainting. The worker's card is
the richer one (action buttons, `requireInteraction`), so it wins the tie. Any
*other* reminder in the same delta still gets announced.

Two bounds keep this from misfiring. Only rows **due within 30 minutes** are
announced (the inbox repaints regardless): a device with an empty IndexedDB
pulls the whole recent inbox on its first sync, every row looks new to the
diff, and without the bound a fresh laptop would fire one notification per
historical reminder. Half an hour rather than something tight because the chain
has real slack — a five-minutely cron, a 90s sweep grace, throttled background
timers — all of which is still "just now" to a person, while last night is not.
And overlapping requests coalesce: a resync in flight sets a re-run flag rather
than starting a second sync, since a push and its sweep timer land within
seconds of each other, but it does re-run rather than drop, because the two can
be about *different* reminders.

Finally, the subscription is re-asserted on tab-visible (throttled to 30
minutes, in `useNotifications.ts`) and `pushsubscriptionchange` re-subscribes
and re-registers the new endpoint. `ensurePushSubscription` is an idempotent
upsert keyed on endpoint, so repairing a rotted subscription is just calling it
again — tied to becoming visible because the only moment the repair is worth
anything is when the user is about to rely on it.

## Components

### Backend (`genos-api`)

- `origin/models/chat/unified_models.py` — `MessageReminder` (user,
  message, `remind_at`, `fired_at`, `cancelled_at`). A partial unique
  constraint (`uniq_pending_reminder`) enforces one pending row per
  user+message; a partial index (`reminder_due_idx`) keeps the tick's
  due-scan off the fired/cancelled history.
- `origin/services/message_reminders.py` — the whole lifecycle:
  `validate_remind_at`, `set_reminder`, `cancel_pending`,
  `pending_for_user`, `fire`, `due_reminders`, `fire_due`. Also
  `chat_href`, which builds the deep link (channel, plus the thread
  segment when the message is a reply — opening the parent chat leaves a
  thread reply out of sight).
- `origin/views/chat/pin_flag_views.py` — `MessageReminderView`
  (POST/DELETE) and `MessageReminderListView` (GET). The flag endpoints in
  the same module call `cancel_pending` on complete/delete, which is where
  invariant 2 is enforced. The GET also runs `warn_if_overdue` over the rows
  it just read: a dispatcher that is not running says nothing about itself,
  and this is the only request that looks at exactly the evidence.
- `origin/services/webpush_dispatch.py` — `schedule_push_for_reminder`,
  and the `skip_visible` parameter on `_queue_push` that lets it bypass
  presence.
- `origin/services/webpush_gating.py` — the `message_reminder` category
  (on by default, coarse-gated by `enable_inbox`).
- `origin/management/commands/message_reminder_tick.py` — the cron entry
  point; logs `fired/skipped/due` and warns when `max_late_seconds` shows
  the tick falling behind. It drains to-do reminders in the same pass (each
  kind with its own `--limit`, reported on its own line) and keeps its
  message-era name so the Railway service needs no change.
- `origin/services/reminder_window.py` — `validate_remind_at`,
  `MAX_HORIZON`, `warn_if_overdue`. Lifted out of `message_reminders` when
  the to-do kind arrived, and re-exported from it, so "not the past, not
  beyond a year" stays one behaviour rather than two that drift.
- `origin/management/cron_command.py` — `CronCommand.drain_passes()` and the
  `--drain-seconds` / `--drain-interval` arguments every cron command inherits.
  Shared with the webhook dispatcher, which sits under the same cron floor.
- the `reminder-tick` service in `.railway/railway.ts` + `railway-reminder-tick-entrypoint.sh` —
  the Railway cron service: `*/5 * * * *` with `--drain-seconds 240`.
- `origin/tests/test_message_reminders.py` — the endpoints, the window
  validation, the flag couplings, idempotent firing, moot retirement.

### API

| Method | Path | Body / result |
| --- | --- | --- |
| POST | `/api/v3/messages/{message_id}/reminder/` | `{"remindAt": "<ISO instant with offset>"}` → `{reminder, flag}`, 201. 400 for a naive, past or >1y instant. |
| DELETE | `/api/v3/messages/{message_id}/reminder/` | 204, idempotent. Leaves the flag alone — "stop nagging me" is not "forget about this". |
| GET | `/api/v3/reminders/` | `{reminders: [...], server_time}` — the caller's pending reminders, soonest first. |

### Frontend (`genos-frontend`)

- `src/features/chat/utils/reminderPresets.ts` — preset math, the
  `formatReminderTime` display rule (time alone today, weekday within the
  week, date beyond it — via `toLocaleString`, so each locale gets its own
  ordering and 12/24h clock), and the `datetime-local` conversions.
- `src/services/channel/channelService.ts` — `reminderByMessageId` +
  `remindersVersion` on the snapshot; `setReminder`, `cancelReminder`,
  `fetchReminders`. The flag handlers drop the local reminder when a flag
  is completed or removed, mirroring the server cascade. Reminders travel
  over HTTP rather than the socket the flag mutations use: they are
  per-user state with nobody to broadcast to, and the request carries an
  instant that can be refused — a fire-and-forget emit has nowhere to put
  that answer.
- `_scheduleReminderSweep` — one timer for the soonest pending reminder
  that re-reads the pending set shortly after its time. Without it a
  delivered reminder would keep claiming, until the next reload, that a
  nudge was still coming.
- `src/features/chat/hooks/useMessageReminder.ts` — the per-message
  subscription used by both More menus and the flagged row.
- `src/features/chat/components/modals/ModalRemindMe.tsx` — the picker. A
  dialog rather than a nested submenu: the thread bubble's menu is a
  hand-rolled portal with no submenu support, and a date field inside a
  hover menu is unusable on touch.
- `BubbleMoreMenu.tsx` / `BubbleThreadMoreMenu.tsx` — the "Remind me…"
  item, directly below "Flag for later". Once set, the item's label *is*
  the time, so the menu answers "when?" without a second click.

  Both menus report `onMenuOpenChange(true)` for as long as **either the
  menu or a dialog opened from it** is on screen, and the bubbles keep the
  hover toolbar mounted while that holds. The dialogs live inside a toolbar
  that exists only while the cursor is on the bubble, so reporting just the
  menu's own state let an open dialog be unmounted the moment the pointer
  moved away. The reminder picker exposed it in production: its
  `datetime-local` field opens the browser's own date picker *outside* the
  bubble, so moving the mouse towards a date closed the whole dialog before
  anything could be clicked. `ThreadMessageBubble` needed a second fix for
  the same symptom — its toolbar was mounted as `<BubbleActions />`, an
  inline component, so React rebuilt the subtree (resetting the menu, closing
  the dialog) on every re-render of the bubble.
- `chatListItemForFlagMessages.tsx` — the reminder chip on the flagged
  row, so the list can tell a bookmark apart from one that will come back
  on its own.
- `src/features/inbox/utils/inboxItemTypes.ts` — the single
  activity-vs-request split, read by the Inbox tabs, the card's
  approve/reject gate, and the tab counts (see `inbox-read-state.md`). Reminders (9) join
  activities (0) and the digest (6). It is one module because those three
  had drifted apart before: the digest could not be approved yet still
  made the badge claim there was something to approve.

Live delivery (see the section above) adds five more, all shared with the to-do
kind:

- `src/features/inbox/inboxResyncEvent.ts` — the `"inbox:resync"` window event,
  its `reason` / `deliveredTag` detail, and `requestInboxResync()`.
- `src/hooks/inbox/useInboxResync.ts` — the listener: delta sync, repaint,
  announce. Mounted **once** in `App.tsx` beside `useNotifications`, not inside
  `useInboxManagement` — that hook has neither the token nor the manager, and a
  per-route mount would leave the app deaf to a sweep on most screens. Its
  inputs are held in a ref so the listener is installed once and never torn
  down: a sweep firing in a re-subscribe gap is simply lost, since each
  reminder's timer fires exactly once.
- `src/services/notifications/reminderNotice.ts` — `isReminderItem`,
  `reminderIntentId`, `isReminderTag`, `notifyReminderDue`. Composes the card
  from optionals so it reads in the viewer's language, and deliberately leaves
  `senderId` unset: the manager drops any intent from the current user, and
  reminding yourself about your own message is an ordinary thing to have asked
  for.
- `src/services/notifications/pushBridge.ts` — binds the service-worker
  `message` channel once: a reminder-tagged `push-received` becomes a resync,
  and a `pushsubscriptionchange` renewal re-registers the endpoint.
- `public/sw.js` — forwards every push to every tab
  (`matchAll({type: "window", includeUncontrolled: true})`) and handles
  `pushsubscriptionchange`. The OS card is shown regardless of whether any tab
  took the message, and a `postMessage` that throws cannot prevent it.

Reminders are **not** cached in IndexedDB — one small GET at boot, and a
stale cached row would promise a nudge the server has already delivered.

## Testing

Backend: `python manage.py test origin.tests.test_message_reminders`, plus
`origin.tests.test_cron_command` for the drain loop (that one is shared, so a
change to it can break the webhook dispatcher too).
Frontend: `ReminderPresets`, `ChannelServiceReminders`,
`InboxBubbleMessageReminder`, `BubbleMenuOverlayLifetime` under
`src/__tests__/`, and for live delivery `ReminderNotice`, `InboxResync`,
`PushBridge` and the push describes in `ServiceWorkerCaching`.

Manually: set a reminder for ~2 minutes out, confirm the message appears in
the flagged list with its chip, then wait for the push and the Activities
card. Unflag a message with a pending reminder and confirm nothing arrives.
In both the main chat and a thread, open the custom date picker and move the
mouse off the message before clicking a date — the dialog must survive it.

Two more to check specifically, because both shipped broken and neither is
visible from the server side. **Do not reload while waiting**: the Inbox list
must gain the row on its own. And a notification must appear even on a device
whose push is not working — the honest way to test that is to revoke
notification permission for the site, leave the tab visible, and confirm the
in-app toast still arrives. Then leave a tab hidden for an hour and come back:
exactly one card per reminder, not two (the shared tag), and the subscription
revalidation should have run on becoming visible.

## Limits

- Resolution is the **drain pass**, about a minute, never before the time
  asked for. Not the cron interval — the schedule is five-minutely and the
  passes inside a run are what keep the resolution.
- A reminder due in the ~60s gap between one run's last pass and the next
  run's first waits for that next run. Widening `--drain-seconds` to close it
  would risk overlapping runs, which Railway resolves by *skipping* the new
  one — a worse failure than a minute's lateness.
- Horizon is one year (`MAX_HORIZON`).
- Snooze is "set another time" — there is no one-tap snooze on the
  delivered notification yet.

## Task comments

A task comment is also written as a v3 `Message` (a thread reply under the PM task header, id
`uuid5(NS, "{task_id}-{comment_id}")`, `metadata.taskCommentId` set). A comment's flag and reminder are the
message ones on that row, so everything above applies unchanged. `GET /api/v2/task/comment/` returns the mirror's
`messageId` (null when it is missing). The inbox card for such a message links to the Comments tab,
`/workspace/chat/pm/<channel>/thread/<task id>/comment/<comment id>`, which highlights the comment; the generic
`thread/<root>/message/<seq>` link opens the right task but cannot pick the comment (MIP-1437).

### A comment with no mirror

The mirror is written right after the comment is saved, best-effort: a failure is logged and swallowed, because the
comment must never be undone by an observer. A comment left without its mirror cannot be flagged or reminded (its
`messageId` is null, so the menu does not offer either), and it raised no mention activity. There is no background job
that notices (the "drift cron" mentioned in old code comments does not exist). Run, from the API:

```
python manage.py repair_task_comment_mirrors            # report only
python manage.py repair_task_comment_mirrors --apply    # write the missing mirrors
```

The report counts the live comments as `mirrored`, `missing` (what `--apply` writes), `unmirrorable` (the task has no
project or the project has no PM channel, so fix that first) and `tombstoned` (mirror deleted while the comment is live;
left alone). `--task-id`, `--project-id` and `--limit` narrow it. A repaired mirror keeps the comment's sent time and
raises no activity or push. It is idempotent. (MIP-1440)
