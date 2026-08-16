# 21 · Web Push Notifications — Implementation (Slice 1: mentions)

Status: **Slice 1 shipped** — chat & thread **@mentions** are delivered as OS
notifications via the browser's Web Push, working when the app tab is
hidden or closed. Every other category has since been added to the same
path (see "Current limitations"). This doc covers what slice 1 built, how
to configure/test it, and where it has been corrected since.

## Why
Until now, notifications were **in-app only**: the page showed a toast (or
a page-context `new Notification()` when the tab was backgrounded), so a
user only got notified while the SPA was loaded. Web Push lets the server
notify a user when the app tab is **closed**.

## What "works when closed" means (platform reality)
- Tab closed / browser backgrounded → ✅ delivered.
- Desktop browser **fully quit** → the push is queued by the OS push
  service and delivered when the browser next runs (not real-time).
- **iOS** → web push only for an **installed PWA** (Add to Home Screen,
  iOS 16.4+), not Safari tabs. Android Chrome works without the app open.

## Architecture
```
@mention created (Django)                      Browser
  message POST → _allocate_seq_..._with_activities
    → Activity(type=MENTION) rows
    → transaction.on_commit(dispatch_push_for_activities)
        ├─ gate: should_push (push_enabled + enable_mentions + push-default)
        ├─ skip if recipient has a VISIBLE tab (presence: Redis TTL key)
        ├─ load recipient PushSubscription rows
        └─ ThreadPoolExecutor → webpush(pywebpush, VAPID) ──► push service ──► Service Worker
                                                                                  └─ showNotification()
                                                                                  └─ click → focus/openWindow(deep-link)
```
- **Presence** = "has a visible tab", fed by a frontend heartbeat sent
  only while `document.visibilityState === "visible"` → Django caches
  `presence:visible:{userId}` (Redis, ~90 s TTL). The dispatcher skips
  users with that key, so an open/focused tab gets the in-app toast and
  the away user gets the push — no double-notify.
- **No double-notify:** the page suppresses its hidden-tab
  `new Notification()` for the categories web push covers
  (`PUSH_COVERED_CATEGORIES`) when the browser is push-capable; other
  categories still show in-app.

## Components

### Backend (`backend_django/origin`)
- `models/common/notification_models.py` — `PushSubscription` (endpoint +
  p256dh/auth keys, per browser/device) and a `push_enabled` field on
  `NotificationPreference` (independent master for push vs in-app).
- `migrations/0137_notificationpreference_push_enabled_pushsubscription.py`
- `serializers/common/notification_serializers.py` — `PushSubscriptionSerializer`.
- `views/common/notification_views.py` — `PushSubscriptionView`
  (POST upsert / DELETE) and `PresenceHeartbeatView` (POST). URLs in
  `urls/common/urls.py`:
  - `POST/DELETE /api/v2/user/push-subscriptions/`
  - `POST /api/v2/user/presence/heartbeat/`
- `services/presence.py` — visible-tab presence (Redis TTL).
- `services/webpush_gating.py` — `should_push(user, category)`: push has
  its OWN defaults (mentions on), separate from the in-app defaults.
- `services/webpush_sender.py` — `send_web_push(...)` via `pywebpush`;
  prunes dead subscriptions on 404/410; brackets its worker-thread DB use
  with `close_old_connections()`.
- `services/webpush_dispatch.py` — `dispatch_push_for_activities(...)`:
  gate + presence + subscriptions + payload, off-loads the HTTP send to a
  thread pool. Hooked from `views/chat/message_views.py` via
  `transaction.on_commit`.
- `management/commands/generate_vapid_keys.py` — prints a base64url VAPID
  keypair.
- `tests/test_webpush.py` — 13 tests (gating matrix, presence, deep-link
  URL, dispatch decision matrix).

### Frontend (`genos-frontend`)
- `public/sw.js` — minimal hand-written service worker: `push` →
  `showNotification` (supports `icon`, `image`, `actions`,
  `requireInteraction`, `silent`, `tag`); `notificationclick` →
  focus an existing tab (postMessage navigate) or `openWindow(url)`.
- `public/manifest.webmanifest` + `<link rel="manifest">` in `index.html`
  (installability / iOS).
- `src/services/notifications/pushSubscription.ts` — SW registration,
  `pushManager.subscribe`, POST to backend, **auto-re-subscribe on VAPID
  key change**, and the SW→page click-navigation bridge.
- `src/services/notifications/notificationApi.ts` —
  `registerPushSubscription` / `deletePushSubscription` /
  `sendPresenceHeartbeat`.
- `src/services/notifications/notificationManager.ts` —
  `PUSH_COVERED_CATEGORIES` + `isPushCapable()` + the suppression gate
  (`ignored-push-owned`) so the page doesn't duplicate the push.
- `src/hooks/common/useNotifications.ts` — wires subscribe on permission
  grant, the visibility heartbeat, and the click-nav handler.

### Infra
- `Pipfile` + `docker/python/Dockerfile` — `pywebpush` (and pinned
  `django-redis` / `cachetools` that were previously installed ad-hoc).
- `docker/docker-compose.yml` — `WEBPUSH_VAPID_*` env references for the
  backend service.

## Configuration
1. Generate one VAPID keypair (used by BOTH sides — they must match):
   ```bash
   docker compose exec backend python manage.py generate_vapid_keys
   ```
2. Backend env (e.g. `docker/.env` — **gitignored; never commit the
   private key**):
   ```
   WEBPUSH_VAPID_PUBLIC_KEY=<public>
   WEBPUSH_VAPID_PRIVATE_KEY=<private>
   WEBPUSH_VAPID_ADMIN_EMAIL=you@example.com
   # optional — enables sender-avatar icons on cards:
   WEBPUSH_MEDIA_BASE_URL=http://localhost:8890/media
   ```
3. Frontend env (`genos-frontend/.env.local` — gitignored):
   ```
   VITE_VAPID_PUBLIC_KEY=<same public key>
   ```
4. Recreate (env needs `up -d`, not `restart`):
   `cd docker && docker compose up -d backend frontend`.

When VAPID is unset, push delivery is simply skipped — the in-app path is
unaffected.

### Production (Railway)
The `backend-django` service builds from `backend_django/Dockerfile` (which
now `pip install`s `pywebpush`) and runs `migrate` on start, so `0137`
auto-applies. Railway serves HTTPS, so the service worker + push work.

1. Generate a **dedicated production** keypair (do NOT reuse dev keys; a key
   change later invalidates existing subscriptions):
   `cd backend_django && python manage.py generate_vapid_keys`
2. `backend-django` service variables:
   ```
   railway variables --service backend-django \
     --set "WEBPUSH_VAPID_PUBLIC_KEY=<public>" \
     --set "WEBPUSH_VAPID_PRIVATE_KEY=<private>" \
     --set "WEBPUSH_VAPID_ADMIN_EMAIL=you@yourdomain.com"
   # optional (avatar icons):
   #   --set "WEBPUSH_MEDIA_BASE_URL=https://<backend-django-domain>/media"
   ```
3. `frontend` service variable — `VITE_VAPID_PUBLIC_KEY` is **build-time**
   (Vite inlines it), so set it and **redeploy the frontend**:
   ```
   railway variables --service frontend --set "VITE_VAPID_PUBLIC_KEY=<same public key>"
   ```
   It MUST equal the backend's public key (same pair) or the push service
   returns 403.
4. Redeploy `backend-django` (Dockerfile + vars) and `frontend` (VITE var).
   `WEBPUSH_VAPID_PRIVATE_KEY` is a secret — Railway variables only, never
   committed. See also `docs/RAILWAY_DEPLOY.md`.

## How to test
- **Two accounts** (a self-mention creates no Activity → no push). As the
  recipient, grant notification permission. Then from another account,
  @-mention the recipient. With the recipient's tab **closed** (or hidden
  > the presence TTL), they get the OS push; clicking it deep-links to the
  chat.
- Server-side observability: a `[webpush] queue push …` INFO log fires per
  push (in the Django `runserver` output).

## Current limitations
- **Coverage is no longer mentions-only.** Since this was written, push
  grew to every activity category — plain chat messages, non-mention
  thread replies, task comments, inline comments, reactions, inbox,
  reminders, agent-run notices, and task-body / note mentions — each with
  its own `_PUSH_DEFAULTS` entry (all default ON) and its own dispatch
  entry point in `webpush_dispatch`. The bullets below that still say
  "mentions" are describing this slice, not today's behavior.
- **Mute parity: done, with three documented fail-opens.** Both away
  channels (push and email) call ONE predicate — `is_activity_muted` in
  `webpush_gating`, `is_chat_muted` on the plain-message path, which has a
  channel but no Activity row. `muted_chats` covers the coarse per-chat
  mute; `muted_targets` covers per task / thread / note, honoring each
  entry's optional `categories` scope. What deliberately does NOT mute:
  `target_type: "chat"` entries (no UI writes them; `muted_chats` is the
  chat mute), `note` entries without a `note_type` (personal/task/chat
  notes have independent primary keys, so a bare note id names up to three
  notes — the client now always writes the discriminator), and
  category-scoped entries naming a client-vocabulary category the server
  doesn't use (`mention_task_body` vs the server's `mention_task`). Each
  errs toward delivering, because an extra notification is visible and a
  wrongly suppressed one is not. Thread mutes are one notch *stricter*
  than the client's: the server matches `thread_root_id or parent_id`, so
  a nested reply in a muted thread is suppressed away from the app even
  though the client still toasts it. genos-api #342 + genos-frontend #478.
- **FE/BE category coupling:** `PUSH_COVERED_CATEGORIES` (frontend) must
  stay in lockstep with what the server actually pushes — a category
  listed there but not pushed loses its hidden-tab notification; one
  pushed but missing there double-notifies.
- **Deep-link granularity:** a thread mention's push opens the **parent
  channel**, not the specific thread.
- ~~**Presence dead-zone:** a just-hidden tab keeps its visible-key for up
  to the TTL (~90 s); during that window neither the push nor the page
  notification fires for that one event.~~ **Closed** — hiding now clears
  presence explicitly (`clear_visible` in `presence.py`, called from the
  frontend's `visibilitychange` + `pagehide`), so push fires right away.
  The hole it closed was worst on iOS, where a backgrounded PWA's
  JavaScript is suspended after ~30 s: the page had stopped raising its own
  notification while the server was still suppressing push. It is still a
  separate HTTP heartbeat, not folded into the socket `presence.ping`.
- **Dispatch durability:** sends are fire-and-forget on a thread pool (no
  retry / persistence). Productionize with a queue (e.g. RQ on the
  existing Redis), especially before enabling the high-volume plain-chat
  fan-out.
- **403 (key-mismatch) subscriptions are not auto-pruned** (only 404/410
  are) — deliberate, so a backend key misconfig can't wipe every
  subscription on the first send; they log instead.
- **Custom sound** is not possible for background push (a web-platform
  limit); only the OS default (toggled via `silent`). Action buttons /
  large `image` render fully on Android/Windows but are limited on macOS
  (and need the "Alerts" notification style).
- **Card customizations** (`requireInteraction` + an "Open" action) are on
  for mentions by default; not yet per-category configurable. Sender-avatar
  icons require `WEBPUSH_MEDIA_BASE_URL`.

## Suggested follow-ups
Items 1-3 of the original list are done — the plain-`chats` fan-out,
full mute parity, and task-body / note mention coverage all shipped (see
the two corrected bullets above). What remains:

1. The RQ queue for dispatch durability (still fire-and-forget on a thread
   pool), which the high-volume plain-`chats` fan-out now makes more
   pressing rather than less.
2. Thread-accurate deep-links; per-category customization config.
3. A "push" settings toggle (`push_enabled`) in the notification settings UI.
