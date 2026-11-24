# Log archive and status page (Better Stack)

Decision D8 of MIP-2200 (Ken, 2026-11-24): one vendor, **Better Stack**, for
the external log archive and the public status page. Task MIP-2261. One
account, one MFA login.

Why: Railway's log retention is undocumented (`THREAT_MODEL.md` §4.5) and its
logs live in the account an attacker would take over. A second copy in another
vendor's account, kept 90 days, answers both. A status page is what customers
expect during an incident, and `INCIDENT_RESPONSE.md` §6 had none.

**Code state.** genos-api ships its own already-redacted log lines to Better
Stack when two variables are set (`apis/log_shipping.py`). With either unset
nothing is attached and nothing is sent. **Nothing is switched on until Ken
does the steps below.** genos-sockets and genos-collab do not ship yet (a
follow-up task, see §5).

## 1. What Ken does (about 20 minutes, in this order)

1. **Create the account** at betterstack.com with a work email Ken controls.
   Immediately: **Account → Security → turn on two-factor authentication**
   (an authenticator app or a passkey, not SMS), and save the recovery codes
   offline. Invite nobody else.
2. **Create a Telemetry source**: *Telemetry → Sources → Connect source*.
   - Name: `genos-api-production`. Platform: **HTTP** (not a Railway or
     Vector integration; the app sends the logs itself).
   - **Region**: choose Asia / Singapore if the list offers it, otherwise the
     nearest region (decision: cloud region Singapore, Ken 2026-11-22). Write
     down which one was chosen in the task.
   - **Data retention: 90 days** (source settings → Data retention). The free
     tier keeps less; if 90 days needs a paid plan, that is a money
     decision: check the plan page and tell the master the price before
     paying.
3. On the source page copy two values. Treat both as secrets: do not paste
   them into chat, a task, a note or a PR.
   - **Source token** (becomes `BETTERSTACK_SOURCE_TOKEN`).
   - **Ingesting host**, which the page shows as `sNNNN.<region>.betterstackdata.com`.
     The variable is the full URL, `https://<ingesting host>/`
     (becomes `BETTERSTACK_INGEST_URL`).
4. **Set both on Railway, service `backend-django` only** (dashboard →
   backend-django → Variables, or `railway variables --service backend-django
   --set ...` typed by hand so the token stays out of history tooling). Setting
   them redeploys the service. Also confirm `LOG_FORMAT=json` is set there
   (it should be: the shipped lines are the same JSON).
5. **Verify** (one minute after the deploy): in Better Stack open *Live tail*
   for the source. Lines like `{"level":"info","logger":"origin.perf",…}`
   should appear. Sign in to the app once, then search for the `request_id`
   shown by any error answer: the line should be found.
6. **Check that nothing sensitive arrives.** In Live tail search for an email
   address you know exists (`@`), and for `Bearer`, `gnos_` and `eyJ`. None
   should match: the lines are redacted before they leave. If one does, unset
   both variables at once (that turns shipping off) and file a task.
7. **Alerts on the source** (so the archive itself is watched): *Alerts →
   Create alert* → "Source has no logs for 30 minutes", sent to
   `OPS_ALERT_EMAIL`'s address.
8. **Record the facts**: write in the MIP-2261 task the region, the
   retention actually applied, the plan and its monthly price.

To turn shipping off at any time: delete either variable on `backend-django`.
The app keeps logging to Railway as before.

## 2. What the code does (for the next agent)

- `BetterStackHandler` is a second handler beside `console`, added by
  `apis/settings.py` only when `BETTERSTACK_SOURCE_TOKEN` and an `https://`
  `BETTERSTACK_INGEST_URL` are both set.
- Same text as Railway: each record goes through `RailwayJSONFormatter`, hence
  `redact_line`, before it is queued.
- Never blocks or breaks a request: a bounded queue (5000, newest dropped when
  full), a lazily-started daemon thread per gunicorn worker, batches of up to
  100 lines every 2 s, a 5 s HTTP timeout, every error swallowed, no redirects
  followed.
- Counters on the handler: `sent`, `dropped`, `send_failures`.
- A crash can lose the last 2 s of lines and a Better Stack outage loses the
  lines of its duration. The archive is a second copy, not the only one.

## 3. Tamper resistance, honestly

Better Stack holds the copy under a different login, so taking over Railway
does not give the attacker the archive. An attacker who also takes over the
Better Stack account can delete it, so: MFA on, one member only, recovery codes
offline, and no API token for Better Stack kept on Railway or on a laptop (the
source token can only write). The service does not offer an immutable (WORM)
store on the small plans. If an auditor asks for one, that is a plan question,
not a code one; say "retained 90 days in a separate account with MFA, write-only
token" and do not claim immutability.

## 4. Status page: what to monitor and show

Better Stack Uptime: *Uptime → Create monitor*, then *Status pages → Create*.
Use a custom subdomain such as `status.genosai.dev` (a CNAME at Cloudflare,
DNS only, as for the other hosts) once Ken wants it public; before that the
`*.betteruptime.com` address works.

Monitors (HTTP, every 3 minutes on the free plan, alert when 2 checks fail):

| Component on the page | URL | Expect | Real service |
| --- | --- | --- | --- |
| Web app | `https://genosai.dev/` | 200 | `frontend` |
| API | `https://api.genosai.dev/api/v2/health/` | 200 (503 means Postgres unreachable) | `backend-django` |
| Real-time chat | `https://app.genosai.dev/health` | 200 | `backend-flask` |
| Notes collaboration | `https://backend-collab-production.up.railway.app/` | 200 (only once Postgres is reachable) | `backend-collab` |
| Sign-in and certificates | the same four, with *TLS expiry* alert at 21 days | | |

These are the same four checks as genos-frontend's `uptime` probe
(`scripts/uptime-probe.mjs`); the probe stays, it is the free second opinion
and it covers the cron heartbeat, which a public monitor must not.

Page rules:

- Show the four components and the last 90 days. No internal names (`backend-*`)
  on the page, only the names in the first column.
- **Do not add the `/api/v2/health/alerting/` URL**: it describes the alert
  pipeline and is not for the public.
- Manual incident updates are written by Ken. The text says what users see and
  what is being done; no cause guesses and no customer data (the same rule as
  `INCIDENT_RESPONSE.md` §7.3).
- Notifications: turn on e-mail subscribers for the page. In an incident this
  is the "message users in bulk" channel that §7 had no answer for.
- Keep the page's own admin on the same single MFA account.

## 5. Not done yet (tracked)

- genos-sockets and genos-collab do not ship their logs (the Python handler
  does not fit collab; Node needs its own small shipper). Task filed under
  MIP-2258.
- The Better Stack account, monitors and page are Ken's to create. No monitor
  exists until then, so `THREAT_MODEL.md` §10 keeps the status-page gap open
  until step 4 here is done.
