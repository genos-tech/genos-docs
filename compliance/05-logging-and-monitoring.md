# 05. Logging and monitoring

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: [`../operations/ALERTS.md`](../operations/ALERTS.md),
> `SecurityEvent` model (`origin/models/common/security_event_models.py`),
> `apis/log_redaction`, [`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md) §7.

## 1. Rule

Record what is needed to detect and investigate misuse, and nothing more: no
message, task, note or file content, no secret, no email, in any log.
Somebody must be told when a security signal fires, within minutes, and
somebody must look.

## 2. What is recorded

| Record | What | Retention | Who reads |
| --- | --- | --- | --- |
| `SecurityEvent` (database) | Sign-ins, resets, key and connection changes, exports, refused-request bursts, operator cut-offs, production commands, shells and inline scripts. Append-only (updates and deletes are refused by the model). Holds IP and user agent | 365 days by default (`SECURITY_EVENT_RETENTION_DAYS`, never below 90). IP and user agent blanked at account deletion | The owner; a team owner sees their own team's events in Settings → Security log |
| Application logs (Railway; a second copy at Better Stack is built and **not switched on**, [runbook](../operations/LOG_ARCHIVE_AND_STATUS_PAGE.md)) | Request errors, `security.event` and `security.alert` lines. Secrets and emails are redacted by `apis/log_redaction` in all three backends; an AST scan found no content in logger calls. Gunicorn writes no access log. There is no Sentry | Railway's log retention is `TBD (operator)` | Any Railway project member |
| Cron heartbeats | Each cron records a heartbeat; a missed or failed run raises an alert | with the alert state | the alert tick |
| AI cost and usage ledgers | Per-request cost and credit entries, not content | per the AI metering design | the owner |
| GitHub audit log and Actions logs | Source changes and CI runs. The `uptime` workflow's Actions logs of the public frontend repo are public: nothing secret is printed | GitHub's | the owner |

## 3. What alerts, and who is told

`ops-alert-tick` runs every 5 minutes and emails the owner (`OPS_ALERT_EMAIL`,
through Resend) for: an account-data export; a burst of refused (403)
requests by one key or user; sign-in spraying; an unusual read volume or write
volume over the API and MCP; a failed or missed cron; 5xx bursts; OpenSearch
certificate, host-health and TLS expiry; domain registration; and a silent
probe. An uptime workflow in GitHub Actions (every 10 minutes, outside
Railway) emails the owner when Genos does not answer. How to read and answer
each one is in [`../operations/ALERTS.md`](../operations/ALERTS.md), with the
way to trigger each once. Drill 6 is recorded
(`MIP-617_CLOSEOUT.md`, 2026-11-01); the others are not.

**Response time (target, one person):** read an alert email within 24 hours
on any day; a burst-of-refusals or export alert on an account the owner does
not recognise is treated as a possible incident (policy 12) the same day.

**Acting on a signal.** A burst of refused requests, or a read volume over the
fixed per-minute thresholds, **pauses** the API key or AI-app connection that
caused it (in production since 2026-12-06, MIP-2259). Its owner re-enables it
with the password or a passkey (accounts without a password: policy 02 §4). Plan ceilings on MCP calls are **enforced**
(MIP-2266 comment of 2026-11-24; not re-read since). Reading under them
alerts the owner; the member-facing part of those alerts is in `shadow`
(`SECURITY_READ_PLAN_ALERTS`, MIP-2636) and the thresholds are not yet tuned
(MIP-2652).

## 4. Review

Ken reads the Security log and the alert history weekly and records the
review monthly as a dated task comment (evidence by MIP-2276). A quarterly
check proves the alerts still fire (one alert triggered on purpose, per the
ALERTS runbook).

## 5. Time

Servers and the Railway platform keep UTC time; timestamps in records are
UTC. No separate time service is run (provider-side).

## 6. Protection of the logs

`SecurityEvent` is append-only in application code. Changes made in a Django
shell through `.update()` write no event (gap). Railway logs can be read by
every project member, so the member list is part of access control (policy 02).

## 7. Known gaps

| Gap | Task |
| --- | --- |
| The alerts on reading under the plan limits are not tuned | MIP-2652 |
| No second, separately held copy of the logs until Better Stack is set up | MIP-2296, MIP-2297 |
| No alert for a Railway or GitHub console login or a vendor-side key use | MIP-771, MIP-2280 |
| Railway log retention and readers not recorded | MIP-2645 |
| What an operator types in a shell or inline script is not recorded (only that it ran), and `psql` leaves no row | MIP-2260 |
| The weekly review of §4 has no recorded evidence yet | MIP-2276 |
