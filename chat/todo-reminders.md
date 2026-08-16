# To-do reminders — "remind me about this to-do at 3pm"

Status: **shipped**. Any row in the To-Do pane can be given a time; when that
time comes the to-do is handed back to the user as a Web Push notification and
an Inbox → Activities card that opens the pane focused on that row.

Read [`message-reminders.md`](message-reminders.md) first. This is the same
feature aimed at a different subject, and most of it — who computes "tomorrow
9am", why firing is idempotent, why the cron is the whole delivery, how a
fired reminder reaches an already-open tab — is explained there and not
repeated here. What follows is what *differs*, and what the two share on
purpose.

## Why a second subject

The To-Do pane is a list you open. That is enough for the things you will do
today, and no help at all for the one you have to remember to *look* at:
"chase the vendor on Thursday" sits in Monday's list, correctly, and is not
seen again. The flagged-message problem exactly — a bookmark you have to
remember to revisit — so it gets the same answer, rather than a to-do-shaped
one.

## What differs from the message kind

**No coupling to anything else.** Setting a message reminder also flags the
message, because the nudge needs somewhere to land that the user will look at.
A to-do already *is* that place: the row is the bookmark. So there is no
second object to keep in step, and no equivalent of invariant 1.

**Completion is the cancel.** Ticking a to-do off retires its pending
reminder, in the same transaction as the completion (`ToDoItemDetailView.patch`).
Re-opening the row does **not** restore it: the time asked for has most likely
passed, and a resurrected reminder would fire on the next tick. Three layers
say the same thing, because any one of them can be reached alone:

- the row's ⋮ menu doesn't offer "Remind me…" once the row is completed;
- `POST …/reminder/` refuses a completed to-do with 400;
- a reminder that survived both (completed by another device between setting
  and firing) is retired unfired by `_retire_if_moot` at fire time.

**Ownership is the group's.** `ToDoItemReminder` has no `user` column, unlike
`MessageReminder`. A to-do has exactly one owner, reached as
`item.group.user`, and that is how the whole to-do feature already spells
ownership — `ToDoItem` carries no `user` FK either. It is also why
`uniq_pending_todo_reminder` needs only the item: nobody but the owner can
hold a reminder on it.

**The API lives on the v2 to-do surface**, not v3, since that is where to-dos
are. The POST body is the one exception to that surface's snake_case: it takes
camelCase `remindAt`, because it is the same body the message endpoint takes
and the client sends it from shared code.

## What is shared, and why that is deliberate

| Shared | Where | Why not two of them |
| --- | --- | --- |
| The cron | `manage.py message_reminder_tick` drains both kinds, on one `*/5` Railway service with a minutely internal drain | Every half of a reminder's delivery is the cron's work, so a second cron service would be a second way for a whole feature to fail *silently*. That is how message reminders shipped broken the first time — and a schedule under Railway's cron floor is how they shipped broken the second time. One service to exist is one service to notice. |
| The time window | `origin/services/reminder_window.py` — `validate_remind_at`, `MAX_HORIZON`, `warn_if_overdue`, re-exported by both services | "Not the past, not beyond a year" is one behaviour. Two copies drift, and the drift shows up as one kind accepting a time the other refuses. |
| The push function | `schedule_push_for_reminder(..., category=…)` | Both are the same *kind* of delivery, including the reminder-only `skip_visible=False`. They are separate categories only so the settings panel can silence one without the other. |
| The inbox type | `InboxItems(item_type=9)`, told apart by `item_optionals["kind"]` | Both are "a reminder you set, now due" as far as the activity/request split, the tabs and the Requests badge are concerned. Only the card's wording and its chip differ. |
| The picker | `ModalRemindMe` | Presets and the custom field are subject-agnostic; the caller supplies `onCommit`/`onRemove` and, where the default message-flavoured subtitle doesn't fit, a `description`. |
| The sweep timer | `src/features/chat/utils/reminderSweep.ts` — `reminderSweepDelayMs` | Both clients must re-read rather than expire a reminder locally: only the server knows whether it fired or was retired as moot. One helper means the two can't drift into different ideas of "stale now". |
| The live path | `inboxResyncEvent.ts` + `useInboxResync` | The gap being closed is "a cron filed an inbox row and no socket event announced it", which is a property of the *cron*, not of either subject. Two buses would mean two chances to mount neither. |
| The notice | `reminderNotice.ts` — one module, `kind` switches the wording | The `<kind>:<id>` tag it builds must match the server's push tag byte-for-byte or a device shows two cards for one reminder. That is one contract, and `isReminderTag` has to recognise both kinds anyway: a push carries no `category` field, so the tag prefix is all the service worker's message gives the page to go on. |

The cost of sharing `item_type` is that a to-do reminder could render as
"about this message" if the discriminator were ever dropped, so
`InboxBubbleTodoReminder.test.tsx` asserts both directions — the to-do card
never uses the message wording, and a `kind: "message_reminder"` item still
gets its own.

## Delivery

```
*/5 cron: manage.py message_reminder_tick …          ← one service, both kinds
  └─ one pass per minute inside the run (--drain-seconds 240)
      ├─ message_reminders.fire_due(limit=…)
      └─ todo_reminders.fire_due(limit=…)
            for each pending reminder with remind_at <= now (oldest first):
              ├─ retire if moot (to-do deleted, or already completed)
              ├─ claim: UPDATE ... SET fired_at WHERE fired_at IS NULL   ← the lock
              ├─ InboxItems(item_type=9, optionals.kind="todo_reminder")
              └─ schedule_push_for_reminder(category="todo_reminder")
```

Each kind gets its own `--limit` rather than sharing one budget: a backlog of
one must not starve the other, since they belong to different people and both
are late by definition. Each pass reports a line per kind
(`todo_reminder: 1 fired, 0 skipped (of 1 due, oldest 61s late)`), suffixed
` [pass N]` while draining so a wedged pass is visible in the log.

Why a five-minutely schedule still gives minutely resolution — Railway's cron
floor, and why asking for less than it yields *nothing* — is in
[`message-reminders.md`](message-reminders.md#delivery). It is the same run for
both kinds, so a mistake there takes out both.

The inbox card is composed from `item_optionals` (`preview`, `href`,
`remind_at`, `local_date`, `todo_item_id`) rather than the stored English
`{title, text}` body, so it reads in the viewer's language. Its "Open to-do"
chip routes through the URL-link modal to
`/workspace/todo/<local_date>/item/<item_id>` — the same link the row's own
"Copy link" writes, parsed by `parseInternalUrl.ts` and honoured by the pane's
`focusTarget`, so the row is scrolled to and not merely somewhere on the day.
A blank row is quoted as "Untitled to-do": a reminder about an unnamed to-do
is still about a to-do the user can go and look at.

### Live delivery

Identical to the message kind and shared with it, down to the module: the cron
has no client to relay a socket event through, so `useInboxResync` syncs and
repaints the inbox, and the page raises its own notification deduped against
the server's push by the shared `todo_reminder:{id}` tag. The whole story is
[the live-delivery section](message-reminders.md#live-delivery--how-a-fired-reminder-reaches-an-already-open-tab)
there. One to-do-specific note: the sweep that triggers a resync is armed by
`useTodoGroups`, which owns the to-do reminder set, rather than by
`channelService` — the two callers are the same helper (`reminderSweep.ts`) but
the timers are per-owner.

## Components

### Backend (`genos-api`)

- `origin/models/chat/todo_models.py` — `ToDoItemReminder` (item,
  `remind_at`, `fired_at`, `cancelled_at`), with `uniq_pending_todo_reminder`
  (one pending per to-do) and a partial `remind_at` index so the tick's
  due-scan never walks the fired/cancelled history.
  Migration `0192_todo_item_reminder`.
- `origin/services/reminder_window.py` — the shared window rules, lifted out
  of `message_reminders` when the second kind arrived.
- `origin/services/todo_reminders.py` — `set_reminder`, `cancel_pending`,
  `pending_for_user`, `fire`, `due_reminders`, `fire_due`, plus `owner_of`
  (the one place that spells the `item.group.user` walk) and `todo_href`.
- `origin/views/chat/todo_views.py` — `ToDoItemReminderView` (POST/DELETE),
  `ToDoItemReminderListView` (GET, which also runs `warn_if_overdue` over
  what it just read — nothing else can tell us the dispatcher is dead), and
  the `cancel_pending` call inside the completion branch of
  `ToDoItemDetailView.patch`. Deleting a to-do needs no call: the FK
  cascades.
- `origin/services/webpush_gating.py` — the `todo_reminder` category, on by
  default, coarse-gated by the existing `enable_inbox` column (no migration).
- `origin/tests/test_todo_reminders.py`.

### API

| Method | Path | Body / result |
| --- | --- | --- |
| POST | `/api/v2/todo/items/{item_id}/reminder/` | `{"remindAt": "<ISO instant with offset>"}` → `{reminder}`, 201. 400 for a naive, past or >1y instant, or a completed to-do. 403 for someone else's. Supersedes any pending one. |
| DELETE | `/api/v2/todo/items/{item_id}/reminder/` | 204, idempotent. |
| GET | `/api/v2/todo/reminders/` | `{reminders: [...], server_time}` — the caller's pending to-do reminders, soonest first. |

### Frontend (`genos-frontend`)

- `src/features/chat/components/todo/services/todoReminders.ts` —
  `loadTodoReminders` (returns `undefined` on failure, which is **not** the
  same as "none": the hook keeps what it had rather than telling the user
  their reminders are gone), `setTodoReminder`, `cancelTodoReminder`. The
  mutations *throw*, unlike their fire-and-forget to-do siblings, because the
  picker has to keep itself open when the server refuses a time.
- `src/hooks/useTodoGroups.ts` — owns `reminderByItemId`, `setItemReminder`,
  `cancelItemReminder`, `refreshReminders` and the sweep timer. The same
  owner as completion on purpose: completion cancels the reminder server-side,
  and split across two owners a ticked-off row would go on promising a nudge
  that will never arrive. The boot read rides *alongside* the group/category/
  schedule batch rather than inside it — reminders only annotate rows that are
  perfectly usable without them, so the list the user actually opened must not
  wait on the decoration over it. That sweep also calls `requestInboxResync`,
  which is the to-do side of live delivery: the timer's moment is the only
  signal this client gets that a reminder has fired. Asked for unconditionally
  rather than only when a reminder vanished from the set — the two reads race,
  and a resync that finds nothing new is one `?since=` request that notifies
  nobody.
- `ToDoPane` → `TodoGroupCard` → `TodoCategorySection` → `TodoItemRow` — the
  props are threaded the whole way rather than read from context, and they are
  optional: a surface that doesn't wire them up simply doesn't offer the
  option.
- `TodoItemMoreMenu.tsx` — the "Remind me…" item. Once set, the label *is* the
  time ("Reminder: 3:00 PM"), so the menu answers "when?" without a click.
- `TodoItemRow.tsx` — the bell on a scheduled row, same icon as that menu item
  and reading the same `reminderLabel` string, so the two can't disagree about
  a time the user is relying on. It exists because the menu is closed at rest:
  without it a resting list looked identical whether a row was coming back on
  its own or not. It is the row's one non-button icon — it reports, and the
  menu keeps sole ownership of changing or removing the reminder. It stays on
  a completed row a reminder outlived, since hiding it would deny something
  that exists.
- `src/features/inbox/components/InboxBubble.tsx` — the `kind` switch: the
  sentence, the type chip's label, and the open chip's icon and wording. The
  quoted preview and the deep-link plumbing are shared with the message card.
- `src/services/notifications/categories.ts` — the `todo_reminder` toggle
  under the existing `inbox` group.
- i18n: `en/chat.ts` (`todoPane.remindMe`), `en/inbox.ts`
  (`requestTypes.todoReminder`, `todoReminder`), `en/services.ts` (the
  category label + description), and the same keys in all six other locales.

## Testing

Backend: `python manage.py test origin.tests.test_todo_reminders` (and
`test_message_reminders` alongside it — they share the window helper and the
cron).

Frontend, under `src/__tests__/`: `TodoItemRowRemindMe`,
`InboxBubbleTodoReminder`, `ReminderSweepDelay`, and the reminder describe
block in `hooks/useTodoGroups`. Live delivery is covered by the shared suites
(`ReminderNotice`, `InboxResync`, `PushBridge`, `ServiceWorkerCaching`), which
assert both kinds rather than only the message one — `ReminderNotice` in
particular pins the `todo_reminder:{id}` tag format, since that string is the
whole contract with `todo_reminders.fire`.

End-to-end in the local stack (from `genos-platform/docker`), which is the only
way to see the cron and the push together:

```
docker compose exec api python manage.py message_reminder_tick --dry-run
docker compose exec api python manage.py message_reminder_tick
```

Set a reminder ~2 minutes out on a to-do, confirm the row's menu names the
time, then wait for the push and the Activities card and follow its chip back
to the row. Then tick a to-do off with a pending reminder and confirm nothing
arrives.

## Limits

- Resolution is the drain pass, about a minute, never before the time. The
  Railway schedule itself is five-minutely; see
  [`message-reminders.md`](message-reminders.md#limits).
- Horizon is one year (`MAX_HORIZON`), shared with message reminders.
- One pending reminder per to-do — a second is a change of mind, not a second
  nudge.
- Reminders are not cached in IndexedDB (one small GET at boot); a stale
  cached row would promise a nudge the server has already delivered.
- No recurring reminder. `ToDoSchedule` already materialises a recurring
  *to-do*, which is the usual want; "nudge me every Friday about this one row"
  is not expressible.
