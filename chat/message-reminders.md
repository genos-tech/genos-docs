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
minutely cron: manage.py message_reminder_tick
  → message_reminders.fire_due()
      for each pending reminder with remind_at <= now (oldest first):
        ├─ retire if moot (message deleted, or no active flag)
        ├─ claim: UPDATE ... SET fired_at WHERE fired_at IS NULL   ← the lock
        ├─ InboxItems(item_type=9)      → Inbox “Activities”
        └─ schedule_push_for_reminder() → Web Push (category message_reminder)
```

⚠️ **Both halves of that delivery are the cron's work, so no cron means no
reminder — silently, and now for both kinds of reminder.** Setting one still succeeds, the flag and the "reminder
set for …" chip still appear, and then nothing arrives: no push, no inbox
card, no log line. The feature shipped before its Railway service existed
and failed exactly this way in production. Creating the service is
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
- `railway-reminder-tick.toml` + `railway-reminder-tick-entrypoint.sh` —
  the minutely Railway cron service (`* * * * *`).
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
  approve/reject gate, and the Requests badge. Reminders (9) join
  activities (0) and the digest (6). It is one module because those three
  had drifted apart before: the digest could not be approved yet still
  made the badge claim there was something to approve.

Reminders are **not** cached in IndexedDB — one small GET at boot, and a
stale cached row would promise a nudge the server has already delivered.

## Testing

Backend: `python manage.py test origin.tests.test_message_reminders`.
Frontend: `ReminderPresets`, `ChannelServiceReminders`,
`InboxBubbleMessageReminder`, `BubbleMenuOverlayLifetime` under
`src/__tests__/`.

Manually: set a reminder for ~2 minutes out, confirm the message appears in
the flagged list with its chip, then wait for the push and the Activities
card. Unflag a message with a pending reminder and confirm nothing arrives.
In both the main chat and a thread, open the custom date picker and move the
mouse off the message before clicking a date — the dialog must survive it.

## Limits

- Resolution is the cron interval: a reminder fires within about a minute
  of its time, never before it.
- Horizon is one year (`MAX_HORIZON`).
- Snooze is "set another time" — there is no one-tap snooze on the
  delivered notification yet.
