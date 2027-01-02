# Alerts

What pages Ken, how, and what to do when it does. Written for MIP-772. Every
alert email links to a section of this file, so the section headings below are
part of the contract: genos-api's `RUNBOOK_ANCHORS` and genos-frontend's
`uptime-probe.mjs` link to them by name. Rename one and the links in every
alert go dead.

| Alert says | Section |
| --- | --- |
| `Account data exported`, `Burst of refused requests` | [Security alerts](#security-alerts) |
| `Skill held for review`, `Skill reported`, `Skill hidden after reports` | [Security alerts](#security-alerts), then [Skill moderation](#skill-moderation) |
| `Cron … failed`, `Cron … hasn't succeeded for …`, `Cron … has never succeeded`, `The outside uptime probe hasn't checked in` | [Cron failed or missed](#cron-failed-or-missed) |
| `10+ server errors in 60 s` | [Server errors](#server-errors) |
| `OpenSearch … certificate expires in …`, `… no longer verifies` | [Certificate expiring](#certificate-expiring) |
| `OpenSearch disk is N% full`, `OpenSearch heap has been over N%`, `OpenSearch index holds N documents` | [OpenSearch capacity](#opensearch-capacity) |
| `Huddles have used N% of this month's minutes of all teams` | [Huddle minutes](#huddle-minutes) |
| `Stripe rejected STRIPE_SECRET_KEY: …` | [Stripe key rejected](#stripe-key-rejected) |
| `The uploads disk is N% full` | [Uploads disk](#uploads-disk) |
| A failed `uptime` run in genos-frontend | [Uptime](#uptime) |

---

## The channel (decided 2026-10-21)

**Email, to `OPS_ALERT_EMAIL`, from two senders.** No new vendor: Ken chose
Resend email over Slack or push, and to put off a hosted uptime service, so
everything below runs on what was already paid for.

1. **Resend, from the `ops-alert-tick` cron** (genos-api). Every five minutes
   it mails whatever alerts are waiting, all in one message, subject
   `[Genos alert] <first alert> (+N more)`. It covers everything that happens
   **inside** Railway: security alerts, failed or missed crons, 5xx bursts and
   the OpenSearch certificates. Set up in
   [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.20.
2. **GitHub, from genos-frontend's `uptime` workflow.** Every 10 minutes it
   checks production from outside Railway: the four hosts, their TLS
   certificates, the `genosai.dev` registration, and the ops-alert-tick cron
   itself. It sends nothing: a failed run **is** the alert, through GitHub's own
   "Run failed" email. It covers whatever would stop Railway from telling
   anyone, including Railway itself being down.

GitHub drops most of its own schedule: the workflow ran a few times a day,
not 144. A Cloudflare Worker cron (`genos-platform/tools/uptime-dispatch`)
starts it every 10 minutes through `workflow_dispatch`, **once deployed**
(steps in its README). The workflow's own `schedule` stays as a fallback.

The two watch each other. The probe asks genos-api's
`/api/v2/health/alerting/` whether the tick is sending, and fails if it isn't.
Each of those calls is also the probe's heartbeat, and the tick mails if the
probe goes silent for two hours. GitHub disables a public repo's schedules
after 60 days without a commit, so that silence is a real case, not a theory.

What was put off: a hosted uptime service (UptimeRobot, Better Stack). Its
checks would be more frequent and from more places than a GitHub runner, but
it's another account and keys. Revisit when there's room for one; the probe's
checks would move over unchanged.

### At night

Security alert mails are to trigger a sound rule on the operator's phone
(decided 2026-11-29, MIP-2637). The rule lives on the phone, not in code, and
it was tested on 2026-12-11: a test alert was heard.

### One incident, one message

The tick mails each incident **once**. It doesn't mail resolutions, so when
an alert stops, nothing is sent: check the state in the Django shell (below).

- An alert is keyed by what makes two alerts the same incident: `cron:<name>`,
  `security:<action>:<caller>`, `server_errors`, `cert:opensearch-ca`,
  `cert:opensearch-node`. While it's open, a recurrence adds to its count
  (the state query below shows it) and isn't sent again.
- **A rejected Stripe key** is a state too, resolved by the next call Stripe
  accepts. It never reopens: rejected again, it is a new incident and mails.
- **Crons and certificates** are states. A cron's incident resolves on its next
  successful run; a certificate's, on the first check that finds it fine. One
  that fires again within six hours of resolving reopens the same incident,
  already sent, so a cron that fails every other run mails once.
- **Security alerts and 5xx bursts** are events, so nothing reports them
  fixed. Each resolves after an hour with no recurrence, but only once it has
  been mailed. The next one after that is a new incident and mails again.

The uptime workflow does the same thing its own way: a run fails only when a
check **starts** failing. While a check stays down, each run passes with a
`Still failing:` warning in its summary, and the run after it recovers logs
`Resolved:`. Its failing set lives in the Actions cache between runs.

### Looking at the state

All alerts, newest first, from backend-django:

```bash
railway ssh --service backend-django "python manage.py shell -c \"
from origin.models.common.ops_models import OpsAlert, CronHeartbeat
for a in OpsAlert.objects.order_by('-opened_at')[:20]:
    print(a.opened_at.strftime('%Y-%m-%d %H:%M'),
          'open' if a.resolved_at is None else 'resolved',
          'sent' if a.notified_at else 'UNSENT', a.occurrences, a.summary)
for b in CronHeartbeat.objects.order_by('name'):
    print(b.name, 'ok', b.last_succeeded_at, 'failed', b.last_failed_at, b.last_error[:80])
\""
```

What the tick would do right now, without sending: run it by hand with
`--dry-run` ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.20). It still
records new alerts, but stamps nothing as sent.

---

## Security alerts

Raised by an `alert.*` security event (MIP-725), and by a Genos Skill that waits
for you ([Skill moderation](#skill-moderation)). The two oldest events are below;
read volume has its own part, [Unusual read volume](#unusual-read-volume).

- **`Account data exported (user:<id>)`**: someone used Settings → **Export
  your data** → **Download my data**. That's the one action that hands a
  person's whole history to whoever holds the session. Expected when the user
  asked for it; worth a look when they didn't.
- **`Burst of refused requests: N in 60 s (<caller>)`**: one API key or
  signed-in user was refused (403) `SECURITY_FORBIDDEN_BURST` times (default
  20) in one minute. That's someone probing what a key or account can
  reach, or a script that's lost its permissions and keeps trying. When the
  caller is an API key or a connected app, it is also paused
  ([Automatic pausing](#automatic-pausing)).

The caller is `key:<api key id>`, `user:<user id>` or `ip:<address>`.

### Automatic pausing

`CREDENTIAL_AUTOSUSPEND_MODE=enforce` on backend-django since 2026-12-06
([MIP-2259](https://genosai.dev/workspace/tasks/project/1/task/3351)). A burst
of refused requests, or a read volume over the absolute minute numbers below,
**pauses that API key or connected app** and writes `credential.suspended`.
The owner re-enables it in Settings with their password (`credential.resumed`;
accounts without a password:
[access control](../compliance/02-access-control.md)). Nothing is deleted or
revoked. To go back to logging only, set the variable to `shadow`.

### A signed-in session reads very much

**`Unusual read volume: <n> calls in the last <hour or day>, <n> MB, by a signed-in session
(user:<id>)`**: one person's own apps (web, desktop, phone) read far more than an ordinary day
needs. It is counted per person, whatever the browser. It is a call to look, like the alerts below.
Possible causes: a stolen session, a script, or a very large team opened again and again.

1. Look at the person's last sign-ins and places in the security events.
2. Ask them. If it was not them, end their sessions (`manage.py operator_cutoff`, or they reset
   their password), then follow [`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.7.
3. If it was ordinary use, raise the number on backend-django: `SECURITY_SESSION_CALLS_PER_HOUR`,
   `SECURITY_SESSION_CALLS_PER_DAY`, `SECURITY_SESSION_MB_PER_HOUR` or
   `SECURITY_SESSION_MB_PER_DAY` (0 turns one off). The `security.session_volume` log lines show how
   high ordinary hours go.

### A daily total is used up

**`Demo sign-ins: the total of <n> a day is used up`** or **`Contact form mails: ...`**: all callers
together reached the day's total, and new ones are asked to try again later. If it is a script,
leave it: the total did its work. If it is real interest (a launch day), raise
`DEMO_SIGNINS_PER_DAY` or `CONTACT_MAILS_PER_DAY` on backend-django (0 turns one off).

### Unusual read volume

**`Unusual read volume (<caller>)`**: one API key, connected app
(`oauth:<id>`) or person read much more than usual through the public API or
MCP. Only successful reads are counted. What to do:
[`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.7.

Thresholds (after [genos-api #1416](https://github.com/genos-tech/genos-api/pull/1416),
[MIP-2636](https://genosai.dev/workspace/tasks/project/1/task/3740); all are
variables on backend-django, read at process start, and **none has to be set**):

| Window | Alerts when | Core (60/min, 3,000/day) | Pro (120, 10,000) | Max (240, 30,000) |
| --- | --- | --- | --- | --- |
| Minute, absolute | `SECURITY_READ_CALLS_PER_MINUTE` 300 or `SECURITY_READ_CHARS_PER_MINUTE` 3,000,000 | same for all | | |
| Minute, under the plan | `SECURITY_READ_PLAN_PERCENT_MINUTE` 75% of the per-minute limit | 45 calls | 90 | 180 |
| Hour | the smaller of `SECURITY_READ_CALLS_PER_HOUR` 5,000 and `SECURITY_READ_PLAN_PERCENT_HOUR` 25% of the daily limit; or `SECURITY_READ_CHARS_PER_HOUR` 20,000,000 | 750 | 2,500 | 5,000 |
| Day (sliding, so midnight UTC does not reset it) | the smaller of `SECURITY_READ_CALLS_PER_DAY` 20,000 and `SECURITY_READ_PLAN_PERCENT_DAY` 60%; or `SECURITY_READ_CHARS_PER_DAY` 60,000,000 | 1,800 | 6,000 | 18,000 |
| Daily plan limit hit | a 429 for the day (at once, once a day) | | | |
| Refused again and again | `SECURITY_READ_REFUSALS_PER_HOUR` 30 answers of 429 in an hour | | | |

- A plan with no limit is judged by a comparable one (Free like Core,
  Enterprise like Max). A person's own total uses
  `SECURITY_READ_USER_MULTIPLIER` (2) times the absolute numbers; the share of
  the daily limit is already per person.
- 0 turns one call or character threshold off.
- **Of these thresholds, only the absolute minute numbers can pause a key or
  connected app** ([Automatic pausing](#automatic-pausing)). Everything under
  the plan alerts only.
- **Alerts under the plan** follow `SECURITY_READ_PLAN_ALERTS`
  (backend-django), `shadow` by default (kept by Ken's decision, 2026-12-11).
  With the default, the caller is in the mail and step 1 below does not apply;
  `member` also writes the "Alert: unusual read volume" row to the person's
  security log. Any other value is `shadow`. The absolute minute alert (300
  calls or 3 MB) writes that row in both.
- One mail per caller and incident, for the under-the-plan alerts: further
  windows count into the open incident. The absolute minute alert is an
  incident of its own, so a caller can produce two mails.
- **Read a week of counts** before moving to `member` or changing a number
  (counts only; no caller is printed; the command raises no operator-command
  alert):

  ```bash
  railway ssh --service backend-django "python manage.py read_alert_counts --days 7"
  ```

  It prints alerts and distinct callers per check (`minute`, `hour`, `day`,
  `daily_limit`, `minute_limit`) and plan, and a line per UTC day. One count is
  one alert, so it is what members would have seen in their security logs. A
  check says nothing again for the same caller for an hour (a day for `day`
  and `daily_limit`).
- **New address:** a use from an address not seen for that key in 30 days
  writes the log line `security.shadow new_address key:<id>`.
  `SECURITY_NEW_ADDRESS_SHADOW=false` turns it off. Residual risk accepted
  (2026-12-11); detail in Genos.

### Responding to a security alert

For an export, a burst of refused requests or a volume alert. The wider order
of work is [`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §3.

1. **Read the event.** The email gives the `SecurityEvent id`. From
   backend-django:

   ```bash
   railway ssh --service backend-django "python manage.py shell -c \"
   from origin.models.common.security_event_models import SecurityEvent as E
   e = E.objects.get(event_id=<id>)
   print(e.ts_created_at, e.action, e.actor_id, e.api_key_id, e.ip, e.metadata)
   for x in E.objects.filter(actor_id=e.actor_id).order_by('-ts_created_at')[:30]:
       print(x.ts_created_at, x.action, x.source, x.ip, x.metadata)
   \""
   ```

   The same events are in the Railway logs as `security.event` and
   `security.alert` lines. A team owner sees the team's own events in
   Settings → **Security log**.

2. **Decide whether it was them.** An export from the user's usual IP, after
   a password change or before closing their account, is them. For an
   export with no context, ask the account owner.

3. **If it wasn't, cut access off** with `operator_cutoff`, which writes the
   audit row. Add `--dry-run` first.
   - An API key: `operator_cutoff api-key <id> --reason "<why>"`
     ([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.1). Its owner can also
     revoke it in Settings → **Developer** → **API keys**. A revoked key is
     refused on its next request. An operator revoke sends no notice: tell the
     owner.
   - A connected app: `operator_cutoff mcp-connection <id> --reason "<why>"`
     (§5.1a).
   - A user: `operator_cutoff user <id> --reason "<why>"` (§5.2). Their
     existing tokens are refused on the next request, and their API keys are
     revoked. Once the account is theirs again, have them reset their password,
     then set `is_active=True` from a shell.
   - A leaked credential behind either one: [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md),
     *When a secret leaks*.

---

## Skill moderation

A Genos Skill waits for an operator (MIP-2643):

- **`Skill held for review`**: the publish-time check flagged a public version.
  Nobody but its author can read or run it until you decide.
- **`Skill held for review` … `first public version review`** (MIP-2665,
  decided 2026-11-29): nothing was flagged. It is the first time this skill is
  public, and each one waits for you while authors are few. A team that had it
  keeps using it; only the Hub listing waits. See
  [First public versions](#first-public-versions).
- **`Skill reported`**: a member reported it. It is **still running**: it hides
  itself only when three accounts report it within 7 days.
- **`Skill hidden after reports`**: that happened.

One incident per skill (`skill:<id>`): what follows while it is open adds to its
count and is not mailed again. It resolves after an hour of quiet once sent, or
when you decide, so the next report mails again. For a skill that does harm,
follow the playbook: [`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §5.5 and
§5.8. The mail has the skill's id,
name, visibility and the report's reason code, never the reporter, the note
they wrote or the skill's text.

**A decision needs a staff account** (`is_staff`, active). The queue prints how
many exist; if it is 0, make one before an incident.

1. **Read the queue** (reads only; run bare, it raises no alert):

   ```bash
   railway ssh --service backend-django "python manage.py skills_moderate"
   ```

   It lists every held, hidden and taken-down skill and every skill with an
   open report.
2. **Read the skill.** `skills_moderate --show <skill-id>` prints its text, the
   scan's findings and the open reports. This one raises
   [an unlisted-command alert](#operator-ran-a-command-outside-the-allowlist);
   expected when it is you.
3. **Decide**, without `--apply` first (a dry run), then with it:

   ```bash
   railway ssh --service backend-django "python manage.py skills_moderate --takedown <skill-id> --reason 'Why, shown to the author' --operator <staff username> [--harmful] --apply"
   railway ssh --service backend-django "python manage.py skills_moderate --restore <skill-id> --operator <staff username> --apply"
   ```

   `--harmful` also stops earlier copies until their owners confirm. A restore
   dismisses the open reports. The decision raises an unlisted-command alert
   too. Taking one down stops installs, team runs and the picker at once.
4. **Many at once, or you cannot decide yet:** `GENOS_SKILLS_PUBLIC=false` hides
   every public skill, and stops copies of public skills from running, until
   you set it back.

### First public versions

The first time a skill of a non-official author is made public, it is held even
when the scan passes (MIP-2665). Official skills and private or team skills are
not. Later versions are scanned only. A text the scan flags is held as a scan
hold, whether or not it is the first.

- The author is told: "Thanks! New public skills get a short review before
  they're listed in Genos Hub. We'll list it once it's checked; nothing for you
  to do."
- `--show` prints `Held for: first public version review`. Read the text, then
  `--restore` to list it or `--takedown` with a reason, as above. A version you
  restored is not held again. `--rescan` does not list these holds.
- While held, **only the Genos Hub listing waits** (MIP-2676, decided
  2026-11-29). The teammates or chosen people who had it as a team or shared
  skill keep reading, installing and running it, schedules included, and see it
  as that team skill. They cannot copy it, and nobody outside the team gets it.
  `--show` says so on a second line. A skill that was **private** before is
  readable by nobody but its owner (and co-editors). A `--takedown` stops
  everybody.
- A **scan hold** (flagged text) stops everybody, the team included, even for a
  first public version.
- The restore of a first-review hold tells the author "Your skill /name is now
  listed in Genos Hub". If they made it private while it waited, and for every
  other restore, the notice says it is back.
- Holds made before this shipped (migration 0315) have no record of who had the
  skill, so they stay closed to the team until you decide.
- The rule is the api variable `GENOS_SKILLS_PUBLIC_REVIEW` on
  `backend-django`: `first_public_version` (default, also when unset or
  unknown), `author_first_skill` (hold only while the author has no public skill
  that was let out) or `off`. To set it, also add it to `.railway/railway.ts`
  as `preserve()`, or the next `config apply` drops it. Changing it does not
  release or hold anything already decided.

**After the scan patterns change** (MIP-2647). A version is scanned when it is
published, so skills already listed keep their old result. Once the deploy is
live, scan them again, dry run first:

```bash
railway ssh --service backend-django "python manage.py skills_moderate --rescan"
railway ssh --service backend-django "python manage.py skills_moderate --rescan --apply"
```

It prints how many active public skills it scanned and the ids that would be
held (no names or text). `--apply` holds them as a publish does: nobody but the
author reads or runs them, the author is told and you get one alert per skill.
Read each with `--show` and decide as above. A version you restored is never
held again. Official skills are not held. Both lines raise an unlisted-command
alert.

**Older pinned versions** (MIP-2654). An install runs the version it is pinned
to, so the rescan also lists, as `<skill-id> version <n>`, each older public
version with at least one install that today's patterns flag. Nothing holds
these, with `--apply` too, and they are listed again on the next rescan until no
install is pinned to them. Read one with `--show <skill-id> --version-no <n>`
(MIP-2664; reads only, with today's scan); `--show` alone prints the published
text. To stop it you take down or restrict the whole skill, newest version
included. A retried answer can also reuse an older version that nobody is pinned
to; the rescan does not look at those.

---

## Operator ran a command outside the allowlist

`alert.ops_command_unlisted` (MIP-2260). The subject names the command:
`shell`, a `manage.py` command not on the allowlist in
`origin/services/operator_audit.py`, or `python -c`, `python -` (piped or
REPL) and `python <script>.py` for an inline script that loaded Django. A
read-only count run that way alerts too: the app cannot tell what a script
did. One open incident per command name; repeats join it.

1. **Was it you, or an agent you told to?** Compare the time with the task or
   chat that asked for it.
2. **Read the rows:** `SecurityEvent` with `source="operator"` has the command,
   the redacted arguments, the OS user and the start and end. The code of a
   shell or inline script is not stored.
3. **If nobody expected it,** treat the Railway login as taken over
   ([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §4.3).

---

## Burst of unauthenticated requests

`Burst of unauthenticated requests: N in 600 s (ip:<address>)`: one address was
answered 401 `SECURITY_UNAUTH_BURST_THRESHOLD` times (default 300) in ten
minutes. Operator only: no security event is written, so nothing shows in a
member's security log. The address and last path are in the alert's detail.

1. **Is it one of our own services?** A service that calls the api for members
   (sockets, collab) shares one address: expired sessions there add up.
2. **Otherwise** look for the address in `railway logs --service backend-django`.
   Sign-in, key and token endpoints keep their own per-address limits.

## Use from a new address

`A key or connected app was used from a new address (key:<id>)`: a use from an
address not seen for that key or app in 30 days. Off unless
`SECURITY_NEW_ADDRESS_ALERTS=operator` on backend-django. Operator only, at
most once per credential per day. The address is in the alert's detail.

1. A laptop on a new network or a hosted agent that changes address is the
   usual cause.
2. If it fits nothing the owner does, ask the owner, and revoke the key or
   disconnect the app in Settings.

## A check was skipped

An outside check could not be made, so the request was let through. Repeats
join one open incident, with a count per UTC day in its detail.

- **`Human check unreachable`** (`turnstile.unreachable`): Cloudflare's
  siteverify did not answer. Check [Cloudflare status](https://www.cloudflarestatus.com).
- **`Human check misconfigured`** (`turnstile.misconfigured`): the secret was
  refused. Compare `TURNSTILE_SECRET_KEY` with the widget in Cloudflare.
- **`Breached-password check unreachable`** (`password_breach.unreachable`):
  the range lookup failed, so a new password was accepted without it. Nothing
  to do for a short outage.

---

## Cron failed or missed

Every genos-api cron runs with `--heartbeat <service>`, which records its
start, its success, or its failure with the error in `CronHeartbeat`.

- **`Cron <name> failed`**: a run exited non-zero. The email carries the
  error's first 255 characters. Raised as the run fails, so it is mailed
  within five minutes.
- **`Cron <name> hasn't succeeded for <age>`**: no successful run for longer
  than its schedule allows (`CRON_SCHEDULES` in `origin/services/ops_alerts.py`):
  20 minutes for the five-minutely crons, 35 for the reindexer, 3 hours for
  the hourly ones, 26 hours for the daily ones, a week and 3 hours for the
  weekly dashboard and 32 days for the monthly. The schedule is the cron's
  interval plus slack, so one skipped run doesn't count.
- **`Cron <name> has never succeeded`**: it has started, but no run has ever
  finished. Usually a new service whose variables are wrong.

After adding a cron, deploy it and confirm that it has a heartbeat row after
its first run.

1. **Read the error.** It's in the email, and in `CronHeartbeat.last_error`
   (the state query above). For the full traceback: `railway logs --service
   <name>`, or the dashboard → the service → **Deployments** → the failed
   run.
2. **Run it by hand** to see it fail live. backend-django shares the image and
   most variables: `railway ssh --service backend-django "python manage.py
   <command> --dry-run"` for the commands that have it. The command for each
   service is the `startCommand` in its `railway-<name>.toml`.
3. **Fix it, then trigger one run** (dashboard → the service → **Trigger**,
   or `railway redeploy --service <name> --yes`). A successful run resolves
   the alert.

Causes seen so far:

- **Variables missing on the cron.** Railway doesn't share variables between
  services. Every genos-api cron needs `FIELD_ENCRYPTION_KEYS` and
  `BLIND_INDEX_KEYS` ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §3.2).
- **A schedule under five minutes.** Railway never fires it, so this shows as
  *missed*, never *failed* (see the cron-floor warning under Topology in
  [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md)).
- **`demo-user-cleanup` failing daily** until MIP-783 ships. Expect it as the
  first real alert. It stays one incident while it keeps failing.

### The uptime probe went silent

**`The outside uptime probe hasn't checked in for <age>`** means nothing has
called `/api/v2/health/alerting/` with the right token for two hours. In
genos-frontend's **Actions** tab, open the `uptime` workflow:

- **No `workflow_dispatch` runs in the last 10 minutes** (only if the Worker
  is deployed): open the `genos-uptime-dispatch` Worker's logs in Cloudflare.
  `GitHub answered 401` means its token expired or was revoked; make a new one
  (the Worker's README, "New token"). Select **Run workflow** once meanwhile.
- **"This scheduled workflow is disabled"**: GitHub turned it off after 60
  days without a commit to the repo. Select **Enable workflow**, then **Run
  workflow** once.
- **Runs, but each says `OPS_HEALTH_TOKEN is not set`** or fails with
  `alerting: health/alerting answered 404`: the secret is missing or differs
  from backend-django's. See [Uptime](#uptime).
- **Runs and passes**: the probe can't reach the api. Check the api's own
  health: `curl -s https://api.genosai.dev/api/v2/health/`.

The next successful call resolves it.

---

## Server errors

**`10+ server errors in 60 s`**: backend-django answered `OPS_5XX_BURST`
(default 10) 5xx responses in one minute, counted across all its workers.
501 and 503 aren't counted: the app sends those on purpose when a
dependency is missing or down, and a dead database is the uptime probe's to
report.

1. **Find them in the logs.** Each 500 is logged with its traceback and
   request id. The burst line itself is `ops.alert server_errors` and names
   the path of the request that crossed the threshold. In Railway's Log
   Explorer for backend-django: `@level:error`, which needs `LOG_FORMAT=json`
   ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §9).
2. **Did a deploy just go out?** If the errors started with it, roll back
   first and read later: [`ROLLBACK.md`](ROLLBACK.md) §3.
3. **One path, or all of them?** One path is a code bug in that view. All
   paths at once usually means a dependency: Postgres, Redis or OpenSearch.
   Check each service's status in the dashboard.

The counter lives in the throttle cache (Redis). During a Redis outage, read
the logs directly. Sign-in refuses while Redis is down (MIP-724).

---

## Certificate expiring

**`OpenSearch CA certificate expires in N days`** or **`OpenSearch node
certificate expires in …`**: within `OPS_CERT_WARN_DAYS` (default 30) of
expiry. **`… no longer verifies`**: the node's certificate fails against the
CA the clients hold, which is what clients see after a half-finished renewal.

`make-certs.sh` makes both with a five-year lifetime, and they're renewed
together: the CA's private key is discarded, so every renewal is a new CA and
a new node pair.

1. **Make new ones:** [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.4 runs
   `make-certs.sh` and sets the three `OPENSEARCH_TLS_*` variables.
2. **Roll them out in order**: redeploy `opensearch`, then each client straight
   after. Until a client redeploys it can't reach search
   ([`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md), OpenSearch rows).
3. **Check:** the next tick resolves both alerts. Record the new expiry date
   in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).

The check runs on `ops-alert-tick`, which reads the CA from its
`OPENSEARCH_CA_CERT` and does a handshake (no login) for the node
certificate. If the tick says `Not checked: OpenSearch certificates`, those
variables are missing there.

The public certificates (genosai.dev and the other hosts) are the uptime
probe's: see below.

---

## OpenSearch capacity

**`OpenSearch disk is N% full`**, **`OpenSearch heap has been over N% for M
checks`**, **`OpenSearch index holds N documents`** (MIP-2385). Checked on
every `ops-alert-tick` run (5 minutes) from the node's own stats and a count
of the search alias. Limits, all optional variables on `ops-alert-tick`:

| Alert | Variable | Default |
| --- | --- | --- |
| Disk used | `OPS_OPENSEARCH_DISK_PERCENT` | 70 |
| JVM heap used, sustained | `OPS_OPENSEARCH_HEAP_PERCENT` / `OPS_OPENSEARCH_HEAP_TICKS` | 80 / 3 checks (15 min) |
| Documents in the index | `OPS_OPENSEARCH_DOC_LIMIT` | 150000 |

Why it exists: 1536-dimension float vectors take about 6 KB each, so the
index grows with the corpus (about 2k chunks a day lately, 100k documents by
February 2027). The fix needs a reindex and an eval, so the alert is the lead
time. Each alert resolves by itself once the reading is back under its limit.

1. **Look first:** is it real growth or leftovers? Deleted documents (the daily
   `opensearch-maintenance` cron expunges above 5%), chunks of deleted teams,
   a runaway re-index.
2. **Next step for disk or documents:** either fp16 quantization of the
   vectors (halves vector memory and disk, needs a reindex and the retrieval
   eval) or a bigger Railway volume and node. A bigger volume alone is the
   cheap stopgap for disk.
3. **Next step for heap:** a bigger node (the heap is half the container
   memory), or quantization as above.
4. Never run the reindex inside a production web container: use a cron or
   a dedicated service.

If the tick says `Not checked: OpenSearch capacity`, it can't reach the node
(the reindexer's failures say so too) or the node reported no stats.

---

## Huddle minutes

**`Huddles have used N% of this month's minutes of all teams (used of
total)`** (MIP-3553). All huddles together have used
`HUDDLES_WARN_AT_PERCENT` (default 80) of `HUDDLES_TOTAL_MONTHLY_MINUTES`
(default 5000) for this calendar month (UTC). Minutes are added up per person:
four people for ten minutes is 40.

- **At the total:** nobody new gets into a huddle, also when the person who
  started it has minutes left.
- **At `HUDDLES_END_CALLS_AT_PERCENT` of it** (default 110): the running calls
  end.

The numbers are settings, listed in
[genos-api's README](https://github.com/genos-tech/genos-api#readme).
`reminder-tick` checks the total about once a minute, ends the calls and raises
this alert, so it needs the same values as `backend-django`.

Choose one:

- **More minutes:** raise `HUDDLES_TOTAL_MONTHLY_MINUTES` on `backend-django`,
  together with the LiveKit plan.
- **Leave it:** joins stop at the total and calls end as above. The count starts
  again on the 1st.

The alert goes out once a month for one value of the total: a new total warns
again when that share of it is used. It resolves by itself.

---

## Uploads disk

The volume of `backend-django` that holds every uploaded file (MIP-4075). The limits per person do
not add up to its size, so it is watched as a whole. The outside probe's request to
`health/alerting` measures it every 10 minutes.

- **`The uploads disk is N% full (alert at 70%)`**: nothing is refused yet. Plan more room now.
- **`The uploads disk is N% full: uploads are refused until it has room`**: an upload would have
  left less than 5% of the disk free (1 GB on a disk over 20 GB). That upload got a 507 and the
  person reads that Genos can't take new files right now. Smaller files may still fit. Nothing stored
  is lost, and everything but uploads works.

Choose one:

- **More room:** make the volume of `backend-django` larger in the Railway dashboard. The limits
  follow the new size by themselves.
- **Find what grew:** `python manage.py team_storage_report` prints the bytes of each team by kind of
  file. It leaves out pictures pasted into chats.

Never delete files from the volume by hand: their rows stay behind. Both alerts resolve by
themselves, the second one when the largest allowed upload fits again.

---

## Stripe key rejected

**`Stripe rejected STRIPE_SECRET_KEY: <code>`** (MIP-1062). Stripe answered 401:
the key is expired, revoked or wrong. Checkout, the billing portal, credit packs
and team billing all fail until it is replaced. `api_key_expired` means the key
expired; `authentication_error` means Stripe gave no code, which is the usual
answer to a wrong or deleted key. The same sentence is in backend-django's log
as one ERROR line per process. Stripe's own message is left out, because it can
quote part of the key.

1. In the Stripe dashboard (**Developers → API keys**), look at the key: expired,
   rolled or deleted, and by whom.
2. Make a new one and set it with the `rotate` tool (genos-platform
   `tools/rotate`, `STRIPE_SECRET_KEY`; [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md)).
3. **Check:** the alert resolves on the next call Stripe accepts. Open the plans
   page, or wait: backend-django asks Stripe within an hour. Removing the key
   doesn't close the alert.

A network error or a Stripe outage raises nothing. backend-django asks once a
day, and once an hour while the key is rejected or Stripe can't be reached. The
outside probe's call to `health/alerting` starts that check, so if the probe
stops, only real billing calls report a dead key (the probe's silence has its
own alert).

---

## Uptime

A failed run of genos-frontend's `uptime` workflow. GitHub's email says only
that the run failed. The cause is in the run: its summary lists what's
**New**, what's **Still failing** and what's **Resolved**, and the log has one
`::error::` line per new failure.

**`alerting: the api can't reach Redis`**: `health/alerting` answered 503 with
`redis: unreachable`. Check the Redis service in the Railway dashboard. While it
is down the burst counters count nothing and sign-in refuses. The deploy check
(`/api/v2/health/`) stays 200 on purpose.

**`<host>: <url> answered <status>`** or **`… unreachable (<error>)`**: the
host's health URL, from a GitHub runner, failed twice 20 seconds apart.

| Host | Checks | Service |
| --- | --- | --- |
| frontend | `https://genosai.dev/` | `frontend` |
| api | `https://api.genosai.dev/api/v2/health/` (answers 503 when Postgres is unreachable) | `backend-django` |
| sockets | `https://app.genosai.dev/health` | `backend-flask` |
| collab | `https://backend-collab-production.up.railway.app/` (answers only once Postgres is reachable) | `backend-collab` |

1. Check [status.railway.com](https://status.railway.com): an outage there
   is everyone's.
2. Open the service in the dashboard. A crash loop or failed deploy shows on
   **Deployments**; `railway logs --service <service>` shows why.
3. If a deploy caused it: [`ROLLBACK.md`](ROLLBACK.md) §3.

**`<host>: TLS certificate expires in N days (…), renewal looks stuck`**: the
host's edge certificate has under 21 days left (or a quarter of its lifetime,
for a short-lived one). Railway issues these from Let's Encrypt and renews
them about 30 days before expiry, so one this close has missed renewal.
**`TLS certificate expired`** and **`TLS handshake failed`** are the same
problem, later.

1. Dashboard → the service → **Settings → Networking**: the custom domain
   should show a valid certificate. A domain stuck at "waiting for DNS" can't
   renew.
2. DNS is at Cloudflare. The record must still point at Railway (the CNAME
   targets are in [`EDGE_TLS_POLICY.md`](EDGE_TLS_POLICY.md)). If a host is
   proxied, the certificate the probe sees is Cloudflare's,
   not Railway's.
3. Removing the custom domain and adding it again makes Railway issue a new
   certificate. That host is down until it has one.

**`domain: genosai.dev registration expires in N days`**: under 30 days left
on the registration (registered 2026-05-20 at Cloudflare Registrar, expires
2027-05-20). Renew it in the Cloudflare dashboard → **Domain
Registration**, and check that auto-renew is on and its card is valid. Every
host is on this domain, so an expired one takes everything down.
**`domain: RDAP answered …`** or **`… has no expiration date`**: the
registry's lookup service failed. Usually it clears by itself; if it
doesn't, check the date by hand at `https://pubapi.registry.google/rdap/domain/genosai.dev`.

**`alerting: …`**: the alert pipeline itself, through
`/api/v2/health/alerting/`:

- **`answered 404, so OPS_HEALTH_TOKEN differs`**: the genos-frontend
  Actions secret `OPS_HEALTH_TOKEN` and backend-django's variable aren't the
  same, or backend-django has none. Set both to the same value
  ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.20).
- **`ops-alert-tick last succeeded N min ago`** or **`has never succeeded`**:
  the tick isn't running or is failing, so **no other alert is being sent**.
  `railway logs --service ops-alert-tick`. A failing tick usually says why:
  `OPS_ALERT_EMAIL is not set`, or `Could not send N alert(s): <error type>`
  (Resend refused: check `RESEND_API_KEY` and the Resend dashboard).
- **`N alert(s) unsent for over 15 minutes`**: the tick runs but can't send.
  Same causes as above.
- **`answered 503`** with no reason: the api can't reach its database. The
  `api` check fails too.

While the tick is down, alerts wait as rows rather than being lost. Its first
successful run after the fix sends them all in one email.

---

## Triggering each alert once in production

Do these after setting up §4.20 of [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md),
to prove each path ends in an email. Each one is a real incident, so they
appear in the state query above. Allow five minutes for the tick.

1. **Security, export.** Sign in as yourself → Settings → **Export your
   data** → **Download my data**. Expect `[Genos alert] Account data exported
   (user:<your id>)`. A second export within the hour doesn't mail again.
   (The export is throttled to five an hour.)
2. **Security, refused burst.** Create an API key with the **Read** scope in
   Settings → **Developer** → **API keys**, then POST with it 20 times to an endpoint that
   needs write access:

   ```bash
   for i in $(seq 20); do
     curl -s -o /dev/null -w '%{http_code}\n' -X POST \
       -H "Authorization: ApiKey $KEY" -H 'Content-Type: application/json' \
       -d '{}' https://api.genosai.dev/api/public/v1/tasks/
   done
   ```

   Twenty `403`s; expect `Burst of refused requests: 20 in 60 s (key:<id>)`.
   Run it within one clock minute (the count is per minute, so a run split
   across two counts twice from zero). Then revoke the key.
3. **Cron failed.** Run a command under a drill heartbeat that fails on
   purpose:

   ```bash
   railway ssh --service backend-django \
     "python manage.py ai_cost_dashboard --archive-dir gs:// --heartbeat drill"
   ```

   It exits with `CommandError: 'gs://' names no bucket`. Expect `Cron drill
   failed` with that error. `drill` isn't a watched schedule, so it's never
   reported missed. Resolve it with one successful run:
   `python manage.py ai_cost_dashboard --out /tmp/drill.html --heartbeat drill`.
4. **Server errors.** No endpoint fails on demand, so count ten 500s from a
   shell. They go through the same counter as real ones:

   ```bash
   railway ssh --service backend-django "python manage.py shell -c \"
   from django.test import RequestFactory
   from origin.services import ops_alerts
   r = RequestFactory().get('/ops-alert-drill/')
   for _ in range(ops_alerts.server_error_burst_threshold()):
       ops_alerts.note_server_error(r, 500)
   \""
   ```

   Expect `10+ server errors in 60 s`. Like the burst, run it within one
   clock minute. The real middleware path is covered by genos-api's tests.
5. **Certificate expiring.** Ask for the check with a threshold wider than
   the certificates' lifetime, on backend-django, which has the OpenSearch
   variables:

   ```bash
   railway ssh --service backend-django \
     "OPS_CERT_WARN_DAYS=2000 python manage.py ops_alert_tick --dry-run"
   ```

   It prints `Would send: [Genos alert] OpenSearch CA certificate expires in
   … days`. The dry run sends nothing, but it records both alerts. The next
   scheduled tick, at its own 30 days, finds them fine and resolves them, then
   mails them, marked `Resolved:`. That proves the path ends in an email.
6. **Uptime.** In genos-frontend → **Settings → Secrets and variables →
   Actions**, change `OPS_HEALTH_TOKEN` to a wrong value, then **Actions →
   uptime → Run workflow**. The run fails with `alerting: health/alerting
   answered 404`, and GitHub mails the failure. Put the right value back and
   run it again: it passes and logs `Resolved:`.
7. **Missed cron and the probe.** These take hours to fire, so don't stage
   them. `demo-user-cleanup` (MIP-783) and the first time the probe is
   disabled will exercise them for real. genos-api's tests cover both.

A drill that sends no email: check the state query first (was a row
raised?), then `railway logs --service ops-alert-tick`.

---

## Adding an alert

- **A new cron:** extend `CronCommand` or `HeartbeatCommand`, put
  `--heartbeat <service name>` in its start command in genos-api
  `.railway/railway.ts`, and add
  the name to `CRON_SCHEDULES` with its interval plus slack.
  `test_ops_alerts.TestEveryCronReports` fails until all three agree. The
  backup job (MIP-773) is the next one.
- **A new kind:** add it to `OpsAlertKind`, give it a section here, and put
  its anchor in `RUNBOOK_ANCHORS`.
- **A new public host:** add it to `TARGETS` in genos-frontend's
  `scripts/uptime-probe.mjs`, and to the table under [Uptime](#uptime).

---

## Log archive silent

Applies only while the log archive is in use
([`LOG_ARCHIVE_AND_STATUS_PAGE.md`](LOG_ARCHIVE_AND_STATUS_PAGE.md)).

Better Stack was dropped on 2026-12-11, so this alert does not exist until a log
archive is set up again. When it does: the Better Stack chart alert "no log lines for 30 minutes" ([`LOG_ARCHIVE_AND_STATUS_PAGE.md`](LOG_ARCHIVE_AND_STATUS_PAGE.md) §1 step 7) means backend-django has stopped shipping, or is down. Check the Uptime section first. If the app is healthy, the variables were removed or the Better Stack token was rotated: compare `BETTERSTACK_*` on backend-django (names only) with the source page. The app itself is unaffected; Railway still has the logs.
