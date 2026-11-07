# Email notification channel — design + operations

**Status:** implemented (genos-api #239–#244, genos-frontend #344/#345),
**dark in prod** behind `EMAIL_NOTIFICATIONS_ENABLED` (default off).
Written 2026-08-01, alongside the implementation.

**Why it exists:** before this channel, a user not looking at Genos was
NEVER contacted — the backend sent exactly 4 emails ever (verification,
password reset, team invite, ops cost report). No mention, assignment,
thread reply, or request reached an away user. Web push exists but only
reaches granted browsers on running devices. This was the #1 gap in
[`PRODUCT_READINESS_PLAN.md`](./PRODUCT_READINESS_PLAN.md) §3.1.

Deploy runbook: [`RAILWAY_DEPLOY.md`](./RAILWAY_DEPLOY.md) §4.16–§4.17.

---

## 1. Shape of the channel

```text
event (mention / reply / assign / inbox …)
  └─ schedule_push_* wrapper (webpush_dispatch.py)   ← the ONE wiring point
       ├─ Web Push  (immediate, presence-suppressed)
       └─ EmailNotificationEvent outbox row (post-commit, flag+pref gated)
            └─ email_notify_tick cron (*/5)  → ONE batched email per user
                 · away ≥10 min · no visible tab · source still unread
                 · 30-min cooldown · prefs re-checked · not suppressed
email_digest cron (hourly) → daily unread summary at the user's local 8am
                 · minus everything the coalescer already emailed
```

Design invariants — each of these was deliberate, most are test-pinned:

1. **Email is for the person who LEFT.** Push is immediate;
   email waits (`EMAIL_NOTIFY_AWAY_MINUTES`), cancels if the user comes
   back (presence), drops anything read in-app, and coalesces a burst
   into one message. Nobody gets one-email-per-event.
2. **The enqueue lives in the `schedule_push_*` wrappers, OUTSIDE the
   `vapid_configured()` guard.** Hooking inside the push dispatchers
   would silently disable email in any VAPID-less environment. The ~15
   producer call sites were untouched.
3. **Outbox, not high-water mark.** `EmailNotificationEvent` rows carry
   status/attempts: atomic `PENDING→SENDING` claim (overlapping crons
   can't double-send; `sent_at` doubles as the claim stamp for the
   stale sweep), transport failures retry next tick, FAILED after 5.
4. **Email defaults ≠ push defaults.** Push defaults everything on
   because presence brakes it; email has no brake once it leaves. ON:
   mention_*, task_assign, thread_replies, task_comments, inbox. OFF:
   chats (every message!), reactions, agent_run_done. Unknown
   categories fail CLOSED (push fails open).
5. **Per-category prefs are `email:`-prefixed keys** in the existing
   `category_settings` JSON — server vocabulary, because the server
   reads them. The FE has a dedicated registry (`emailCategories.ts`)
   for exactly this reason: the client's finer keys
   (`mention_task_body` …) would gate nothing. Sync comments pair
   `_EMAIL_DEFAULTS` (api) with `EMAIL_CATEGORY_DEFAULTS` (fe).
6. **Unsubscribe is GET-pure.** Corporate mail scanners prefetch every
   link; the GET renders a confirm page, only POST mutates (RFC 8058
   one-click included). Tokens are `django.core.signing`, salt
   `email-unsub`, NO expiry — an expiring unsubscribe link is a
   compliance failure. Scopes: all / category / digest.
7. **Suppression protects the domain, not the user.** Bounces and
   complaints (Resend webhook → Anymail signal) stop notification
   email; a complaint also flips `email_enabled` off. The 4
   transactional mails deliberately IGNORE the list — a password reset
   must always work.
8. **The email digest is not the agent digest.** All tiers, plain
   unread summary, zero LLM cost, its own `email_digest_enabled` /
   `email_digest_last_sent_at` fields — never shared with the agent
   digest's, or one channel's send would suppress the other. The outbox
   `sent` rows are the dedupe ledger between coalesced mail and digest.
   A scheduled report (Inbox `item_type` 10, [SCHEDULER.md](SCHEDULER.md)) is never listed or
   counted in it, and a member whose only unread item is one gets no mail (MIP-1158).
9. **Locale:** `CustomUser.language`, reported by the client at boot
   exactly like `timezone` (and re-reported on locale switch). Template
   dirs per locale (`emails/ja/…`) with English root fallback — a
   missing translation degrades, never 500s a batch. en + ja shipped.

## 2. Rollout state + order

Everything merged ships **dark**. To go live:

1. Staging: `EMAIL_NOTIFICATIONS_ENABLED=true` on backend-django + the
   two cron services; watch a few days; click a real unsubscribe link
   (catches SECRET_KEY drift between services).
2. Configure the Resend bounce/complaint webhook + signing secret
   (§4.16b) — **hard gate before prod**.
3. Prod flag flip; watch the Resend dashboard + `email tick` logs.

Rollback = unset the flag (enqueue and send both stop; pending outbox
rows just sit) or pause the cron schedules. No migrations to revert.

## 2b. Production incident: the unsubscribe host (2026-08-01)

First live misconfiguration, recorded because it fails SILENTLY.
`API_PUBLIC_BASE_URL` was set to the **frontend** origin on both cron
services. The SPA host answers every path with `200 + index.html`, so:

* the footer unsubscribe link opened the Genos app, not the confirm page;
* the RFC 8058 one-click POST from Gmail/Apple never reached Django.

Nothing errored — the crons ran green. Diagnosis is one curl against the
API host with a junk token: it must answer **400 with the bilingual
unsubscribe page**, and the frontend host must NOT answer it at all.

Guard added the same day: `origin/checks.py` warns at every management
command (`origin.W001` unset, `origin.W002` equals FRONTEND_BASE_URL)
while `EMAIL_NOTIFICATIONS_ENABLED` is true. Warnings, not errors — a
bad unsubscribe host must never stop email from being sent.

## 3. Known gaps / future work

- ~~`muted_targets` is not consulted by push OR email — a muted thread
  still emails.~~ **Closed** (genos-api #342): the two away channels share
  one mute predicate in `webpush_gating` — `is_activity_muted` on the
  activity paths, `is_chat_muted` on the plain-message one — so a muted
  chat / thread / task / note silences email and push alike. Email was the
  worse channel to leak on: the outbox row outlives the moment and still
  sends minutes after the mute. Fail-opens are listed in
  `21_web_push_notifications_implementation.md`; the note branch needs the
  `note_type` the client now writes (genos-frontend #478).
- Every activity category is email-gated but `comments` is NOT: the
  BlockNote inline-comment fan-out has no `_EMAIL_DEFAULTS` entry, and
  `should_email` fails closed, so it can never send. That is a missing
  registration plus a product call on the default (push has it ON), not a
  mute gap — the frontend `EMAIL_CATEGORIES` has no toggle for it either.
- `task_assign` category is wired end-to-end but nothing produces
  TASK_ASSIGN activities yet (assignment rides the mention fan-out);
  the FE deliberately shows no toggle for it until a producer exists.
- Locales beyond en/ja: drop `emails/<locale>/…` template pairs in and
  add the locale to `_TEMPLATE_LOCALES` in `email_notify_send.py`.
- Enqueue-side `should_email` is one query per recipient on the
  plain-message path (matches the existing push cost profile; a
  prefetch would be the optimization if `chats` opt-ins ever grow).
- Transactional templates still don't use the shared `base.html` chrome
  (deliberately untouched in this series).
