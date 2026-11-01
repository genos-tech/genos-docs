# MIP-617 closeout: what only the operator can do

Written 2026-11-01, for the person who holds the Railway, GitHub, Stripe and
vendor logins. It is the **ordered path** through the work in the milestone
that no PR can do: console settings, secret rotation, and decisions. The
detail for each step lives in the doc it links to. This page does not repeat
it, it says what to do first and what was already checked.

Everything here is a runbook step, not a change the repos make. Nothing in it
needs GCP (paused as of 2026-11-01).

## Where things stand (checked 2026-11-01)

| Item | State |
| --- | --- |
| Postgres and Redis public TCP proxies | **Deleted** 2026-11-01. `railway tcp-proxy list` is empty for both |
| Postgres TLS | Verified: `ssl=on`, TLS 1.2 minimum; the api forces `sslmode=require` |
| Edge TLS (all four public hosts) | TLS 1.0 and 1.1 **refused**, 1.2 and 1.3 accepted. Certificates valid to Dec 16 and Dec 26 |
| Cloudflare proxy | **Not in front of any host** (no `cf-ray`; the edge is Railway's) |
| `COLLAB_INTERNAL_SECRET` | Set on backend-django and backend-collab |
| `REDIS_URL` on backend-django | The private `railway.internal` reference |
| `ops-alert-tick`, `security-event-prune` | **Do not exist** in the Railway project. Nothing is mailed |
| `OPS_HEALTH_TOKEN` | Not set anywhere |
| Secret rotation | **None recorded** since Railway's Oct 21 disclosure |

## The order

Do these in order. Each phase makes the next one safe.

1. [**Contain**](#1-contain) (MIP-771, MIP-791 step 0). Nothing you rotate is
   safe while an attacker can still read the console you rotate it in.
2. [**Stand up alerting**](#2-stand-up-alerting-before-you-rotate-mip-772) (MIP-772).
   A cron broken by a bad keyring tells nobody until this exists.
3. [**Remove the dead secret copies**](#3-remove-the-dead-secret-copies). Fewer
   copies, fewer things to rotate.
4. [**Rotate**](#4-rotate-mip-791-mip-733), tiers A to D.
5. [**Dashboard checks and edge decisions**](#5-dashboard-checks-and-edge-decisions-mip-756-mip-754-mip-753).
6. [**Backups**](#6-backups-mip-773) (needs a location decision).
7. [**Self-test and docs**](#7-self-test-docs-and-the-pen-test-mip-774-mip-729).
8. [**Small decisions**](#8-decisions-with-a-recommendation) (a table; most are minutes each).

---

## 1. Contain

**Tasks:** MIP-771 (all of it), MIP-791 step 0.

Anything that can sign in to these consoles can read every secret behind
them. Do the **email account first**: it receives the password resets for all
the rest.

### 1.1 MFA, per account

Use a passkey or hardware key where the console offers one, TOTP otherwise,
SMS only if nothing else exists. Store recovery codes **offline**, not in the
mailbox they protect. Where a console offers no MFA at all, write that down
and treat the email account plus a unique password as its only protection.

| Account | Do | Record |
| --- | --- | --- |
| The email account behind all of these | MFA; recovery codes offline | type, date |
| Railway | MFA; review project members | type, members, date |
| GitHub | MFA; org **Authentication security** → require two-factor for `genos-tech` | type, members, date |
| Cloudflare (DNS) | MFA; review members | type, members, date |
| `genosai.dev` registrar | MFA; registrar lock on | type, date |
| Stripe | MFA; review team | type, team, date |
| Resend | MFA; review members | type, date |
| OpenAI, Anthropic, Google (AI Studio / Vertex / OAuth clients), Cohere, Tavily, GIPHY | MFA where offered | type, date |
| Every other provider in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md) → *Outside Railway* | same | same |

Give the result a home: [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md) now, the
asset inventory MIP-729 adds later.

### 1.2 Railway

- Members: remove anyone who doesn't need it. **Every member can read every
  variable.**
- Revoke API tokens and sessions. (Railway says it revoked all access tokens
  itself; your CLI login had to be redone, which fits. No repo's CI uses a
  Railway token, so revoking breaks nothing.)
- Check your inbox for any mail from Railway about the incident.

### 1.3 Stripe: export **before** you roll anything

Export request logs, events and charges for the window since Oct 20, and look
for anything you didn't make. Rolling a key first destroys the trail.

### 1.4 GitHub

- Review the org audit log (use the web UI) and all app access: installed
  GitHub Apps, authorized OAuth apps, deploy keys, personal access tokens.
- Railway's advice for every customer is to check GitHub audit logs and
  registry logs.

### 1.5 Vendors

Check each AI vendor dashboard for **revocation emails and for usage since
Oct 20**. Railway sent its list of possibly-decrypted keys to providers with a
request to revoke, and some vendors asked for all keys to be revoked, so a key
may already be dead.

**Done when:** every row above has a type and a date, and MIP-791 has a comment
saying so. Then mark MIP-771 done.

---

## 2. Stand up alerting before you rotate (MIP-772)

The code is **merged** (genos-api #406, genos-frontend #518, genos-docs #126).
What's missing is the Railway half. `ops-alert-tick` and `security-event-prune`
don't exist, so today a failing cron or a burst of refused requests tells
nobody.

The full steps are [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.20 and §4.21.
In order:

1. **Create both services** with the `railway add` and `railway variables`
   blocks in §4.20 and §4.21. The values marked *same as backend-django*
   (`FIELD_ENCRYPTION_KEYS`, `BLIND_INDEX_KEYS`, `RESEND_API_KEY`,
   `DEFAULT_FROM_EMAIL`) are read off backend-django. Copy them without
   printing them, for example:

   ```bash
   railway variables --service backend-django --environment production --json \
     | python3 -c 'import json,sys; sys.stdout.write(json.load(sys.stdin)[sys.argv[1]])' RESEND_API_KEY \
     | railway variable set RESEND_API_KEY --stdin --service ops-alert-tick --skip-deploys
   ```

   `--skip-deploys` lets you set several variables and deploy once at the end.
   The `--json` read above is safe only because it's piped straight into
   Python and never shown. Run on its own, `railway variable list --json` or
   `--kv` prints every raw value. Never paste a secret into a terminal that
   logs it.
2. **Schedule and start command. This step is blocked (MIP-857).** The old
   instruction was to set a Config-as-code Path to `railway-ops-alert-tick.toml`
   (and `railway-security-event-prune.toml`). **Railway no longer lets a new
   service opt in to Config as Code** (deprecated; existing files stop working
   on 2026-12-01). Without a Config Path the service falls back to the repo's
   root `railway.toml`, which is the web-server config, so it boots gunicorn and
   crashes on `ALLOWED_HOSTS contains '*' on the web server`. That is what
   happened to `ops-alert-tick` on 2026-11-01, and it is **not** a variable
   problem: don't change `ALLOWED_HOSTS` or add OpenSearch credentials to quiet
   it. What each service needs instead:

   | Service | Cron schedule | Start command | Restart policy |
   | --- | --- | --- | --- |
   | `ops-alert-tick` | `*/5 * * * *` | `sh /app/railway-ops-alert-tick-entrypoint.sh --heartbeat ops-alert-tick` | never |
   | `security-event-prune` | `30 3 * * *` | `python /app/manage.py prune_security_events --heartbeat security-event-prune` | never |

   No web healthcheck on either. How to set these without the file, safely, is
   MIP-857: Railway's IaC is omit-means-delete, so it needs a reviewed `plan`
   before any apply. Until then these two services keep restarting, and each
   restart runs `migrate` against the production database (a no-op today).
3. **The outside probe:** set the same random `OPS_HEALTH_TOKEN` on
   backend-django and as a genos-frontend Actions secret (the command is in
   §4.20 → *The outside check*). Check GitHub → Settings → Notifications →
   Actions has email on.
4. **Redeploy every cron once**, so each picks up `--heartbeat`. A cron not
   redeployed isn't watched.
5. **Verify:** the three commands under *Verify* in §4.20, then genos-frontend →
   Actions → *uptime* → Run workflow, which should say `All checks passed.`
6. **Drills:** [`ALERTS.md`](ALERTS.md) → *Triggering each alert once in
   production*. This is the last acceptance criterion of MIP-772.

> The first tick mails the **whole backlog** in one email. Expect a long first
> message.

**Done when:** the drills each ended in one email. Then change MIP-772 from
Blocked (the Railway incident it was waiting on resolved Oct 26).

---

## 3. Remove the dead secret copies

Checked 2026-11-01 against `main` of each repo and the live variable names:

| Service | Variable | Read by the code? | Action |
| --- | --- | --- | --- |
| `backend-flask` (sockets) | `JWT_SECRET_KEY` | **No.** Nothing reads it since genos-sockets #30 (MIP-754 says delete it) | Delete |
| `backend-flask` (sockets) | `FIELD_ENCRYPTION_KEYS` | **No** | Delete |
| `backend-collab` | `FIELD_ENCRYPTION_KEYS` | **No** (collab reads `JWT_SECRET` and `COLLAB_INTERNAL_SECRET`) | Delete |

```bash
railway variable delete JWT_SECRET_KEY --service backend-flask
railway variable delete FIELD_ENCRYPTION_KEYS --service backend-flask
railway variable delete FIELD_ENCRYPTION_KEYS --service backend-collab
```

Each delete redeploys that service. Do one, check it comes up, then the next.
Re-check the table if either repo changes before you run this.

---

## 4. Rotate (MIP-791, MIP-733)

Railway's disclosure covers **all** environment variables, so Tier C is in
scope. The rules that apply to every tier:

- The **new** value goes live before the **old** one is revoked.
- Setting a variable **replaces** the value. For a keyring, pass the whole
  comma-separated string.
- Consider **sealing** the new values in the dashboard. A sealed variable can't
  be read back by anyone, including through the CLI and the dashboard, which is
  exactly the exposure this incident was about ("every member can read every
  variable"). The catch: you can't read it back either, so keep your offline
  copy (that copy is also what MIP-773 needs). Check that a service referencing
  a sealed variable with `${{…}}` still resolves it before you seal a keyring.
- After each tier, check the ops-alert email and `railway logs` on the crons.
- Fill **Last rotated** in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md) for
  every row you touch. A row still saying *Unknown* was not rotated.
- The procedure per secret is the one in that doc's *When a secret leaks*.

### Tier A: no user impact

| Secret | How |
| --- | --- |
| `STRIPE_SECRET_KEY` | Roll with an **overlap** in the Stripe dashboard, deploy the new one, then end the overlap |
| `STRIPE_WEBHOOK_SECRET`, `ANYMAIL_RESEND_SIGNING_SECRET` | Change together with the endpoint that signs them |
| `OPENAI_API_KEY`, `GEMINI_API_KEY` / `GEMINI_SA_BASE64`, `CLAUDE_API_KEY`, `COHERE_API_KEY`, `TAVILY_API_KEY`, `GIPHY_API_KEY`, `RESEND_API_KEY` | New key at the vendor → set on every service in its row → redeploy → revoke the old. `RESEND_API_KEY` is also on `ops-alert-tick` |
| `OPS_HEALTH_TOKEN` | Set fresh in §2 (both sides must match) |
| `FLASK_SECRET_KEY`, `COLLAB_INTERNAL_SECRET` | New random value. `COLLAB_INTERNAL_SECRET` must match on backend-django and backend-collab, and differ from the JWT key |

### Tier B: the two keyrings, in this order

[`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §3.2 has the loop over all services.

1. New key **first**, old key second, on every service in §3.2. Redeploy.
2. `railway ssh --service backend-django "python manage.py rotate_field_keys --dry-run"`
   must be clean. Then the real run.
3. Drop the old key. Redeploy. Sign in with an existing account to prove it.

Dropping a key before step 2 reports nothing left makes what it protects
unreadable, and makes the email index unfindable: nobody signs in.

### Tier C: disruptive. Pick a window

This signs everyone out.

- `JWT_SECRET_KEY` (backend-django and **every cron**) and collab's
  `JWT_SECRET`, **together**. Confirm production's was generated with
  `openssl rand` per `RAILWAY_DEPLOY.md` §3, not the 2025 dev key.
- `DJANGO_SECRET_KEY`.
- `WEBPUSH_VAPID_*`: breaks every push subscription and needs a frontend
  rebuild.
- GitHub and Google OAuth **client secrets**.
- `GITHUB_WEBHOOK_SECRET`: retire with `rekey_github_webhooks`, don't rotate.

### Tier D: Railway-managed and OpenSearch

- Postgres and Redis passwords: the two-login recipes in
  [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §7.1 and §7.2. First check no
  service holds a **pasted copy** of a URL instead of a `${{…}}` reference.
  (backend-django's `REDIS_URL` already is a reference.)
- `OPENSEARCH_APP_PASSWORD`, then the TLS key, cert and CA **together**.

### The MIP-733 items (same sweep)

1. **WarpStream:** revoke the three account keys (`aks_…`) and the agent key
   that `genos-platform` `infra/deployments` carried. They're in git history
   since 2025-07.
2. **The Genos MCP key:** the old helper script is gone, so do it by hand.
   The current key sits in plaintext in `~/.claude.json` and was printed into
   a local Claude Code transcript on 2026-11-01. Rotate it regardless.
   1. Genos → Settings → API keys → create a new key.
   2. `claude mcp remove genos`, then
      `claude mcp add --transport http genos https://api.genosai.dev/api/public/v1/mcp --header "Authorization: ApiKey <new key>"`
      ([`MCP_SERVER.md`](MCP_SERVER.md) has the exact form).
   3. Revoke the old key. Run `/mcp` to check.
   4. **Never run `claude mcp get genos`:** it prints the key.
   5. The new key will land in `~/.claude.json` in plaintext again. Either keep
      it out some other way, or record the accepted risk in MIP-771.
3. **Older Genos keys:** revoke the two older `gnos_` keys in Settings → API
   keys. (`genos-split/.claude/settings.local.json` no longer exists, so there
   are no lines left to delete.)
4. **GCP service account key:** `secrets/gcp-service-account-key.json` is no
   longer at that path. If it was deleted, still **disable the key in GCP**:
   deleting a file doesn't revoke it. GCP being paused doesn't change that.
5. **genos-frontend and genos-api are public:** Settings → Code security →
   turn on **secret scanning** and **push protection** on both (free on
   public repos).
6. **Required check:** add `gitleaks (required)` to each repo's branch ruleset.

**Done when:** MIP-791's checklist is ticked and no Inventory row says *Unknown*.
MIP-733 closes with it.

---

## 5. Dashboard checks and edge decisions (MIP-756, MIP-754, MIP-753)

### MIP-756: Railway backups, encryption, proxies

Already done: both TCP proxies are deleted. What's left can't be read from
the CLI:

| Check | Where | Record in |
| --- | --- | --- |
| Postgres backups: on? schedule? retention? | Postgres service → Backups | [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §6 |
| Media volume backups (`backend-django-volume`) | backend-django → Volume → Backups | §6 |
| Encryption at rest for databases and volumes | Railway's security docs, or ask their support. If they can't state it, record that | §6 |
| Members who can open the dashboard | Project → Members (done in §1.2) | §6 |

Also set the two proxy rows in §6 to *Off, deleted 2026-11-01*. Note
`postgres-volume` is **500 MB and about 40% full**: relevant to the restore
drill in §6 below.

### MIP-754: edge

Already verified: Postgres TLS, `COLLAB_INTERNAL_SECRET`, `REDIS_URL`, and the
TLS minimum at the edge. Left:

- **Delete `JWT_SECRET_KEY` from backend-flask** (§3 above).
- **Check the api log for `collab body push` errors** after one `update_task`
  body edit with the task open in the editor.
- **Decide Cloudflare per host.** Nothing is proxied today. My lean: **leave
  it off for now.** It would add a challenge surface in front of the Stripe,
  Resend and GitHub webhooks and `/api/public/v1/mcp`, and a 100 MB body
  limit below the api's 200 MiB upload ceiling, for a WAF you'd first have to
  run in log mode for a week. Revisit before launch. Record the decision in
  [`EDGE_TLS_POLICY.md`](EDGE_TLS_POLICY.md).
- **HSTS `preload`:** hard to undo; skip unless you want it.

### MIP-753: repository settings

On genos-api, genos-sockets, genos-collab and genos-frontend: Settings → Code
security → **Dependabot security updates → Enable**. Do **not** turn on CodeQL
"default setup" on genos-api or genos-frontend (the advanced `codeql.yml`
conflicts with it). Decide whether paid GitHub Advanced Security is worth it
for the two private repos (sockets, collab); if not, leave them to the audits
and Dependabot. Branch rulesets: add `pip-audit` / `npm audit` once those
jobs pass.

---

## 6. Backups (MIP-773)

Blocked on MIP-756's answers and on one decision: **where the off-Railway copy
lives.** The requirements, from the task:

- A different provider or account from Railway.
- **Write-only** credentials for the producer and a **retention lock**, so
  nothing on the production side can delete it.
- Dumps encrypted with `age` or `gpg`; the key kept **offline**, apart from the
  dumps.
- Both keyrings (`FIELD_ENCRYPTION_KEYS`, `BLIND_INDEX_KEYS`) kept offline
  too. A restored dump without them can't load a single user.

Pick a provider with object-lock and write-only keys. Backblaze B2 (Object
Lock) is the safe known fit; if you'd rather use Cloudflare, where you already
have an account for DNS, first confirm its bucket supports a retention lock
that the producer's key can't lift. Then:

1. Create the bucket with a retention lock and a write-only key.
2. Schedule the dump (`BACKUP_RESTORE.md` §2.2) including `yjs_documents`, plus
   the media copy (§3.1).
3. Store the `age` key and both keyrings offline; note where in
   [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).
4. **Timed restore** into a scratch database from the **off-Railway** copy,
   following §2.3 to §2.4 and ending with a sign-in by email. Record how long
   it took and how much it would lose in §6 of `BACKUP_RESTORE.md`.
5. Wire a failed backup into the alert channel (a 3-line change, see
   [`ALERTS.md`](ALERTS.md) → *Adding an alert*; ask for it).

---

## 7. Self-test, docs and the pen test (MIP-774, MIP-729)

**MIP-774, passive pass: done 2026-11-01** (details on the task). What's left
for you:

- The **cross-tenant black-box check** with two accounts in two teams, through
  the UI, REST, sockets and MCP. Do it against the **local** stack.
- ZAP's active scan: local stack only, never production.
- File each finding as a task here. One is already filed: **MIP-856**.

**MIP-729:** the documentation (threat model, asset inventory, incident
runbook, `SECURITY.md`) can be drafted without you; only these parts need you:
the MFA facts from §1, the security contact address, and **booking the pen
test**, which should happen after MIP-774's self-test comes back clean.

---

## 8. Decisions, with a recommendation

| Task | Decide | Recommendation |
| --- | --- | --- |
| **MIP-766** | Run `flushexpired`? | **Yes, it's ready.** The refresh lifetime is 7 days and both MIP-619 releases landed Oct 20, so every token minted with the email claim has expired. `railway ssh --service backend-django "python manage.py flushexpired"`, then confirm no row decodes an `email` claim. Optionally schedule it |
| **MIP-767** | Does Stripe need the customer email? | **Keep it.** Stripe uses it for receipts and Checkout prefill. Record Stripe as a processor in the privacy notes and decide whether a Genos email change syncs to the customer |
| **MIP-769** | People-search email | Already decided (option A) and folded into MIP-809. Close it when you're happy the search email can stay while signed in |
| **MIP-734** | Narrow CSP `img-src` | Ask the database which hosts notes actually embed (read-only, hosts only). If it's a handful, **allowlist**; if not, ship the narrow policy in report-only first. Needs a go-ahead before it touches production data |
| **MIP-812** | Retention per table | Set `RETENTION_<NAME>_DAYS` for `agent_runs`, `agent_step_results`, `webhook_deliveries`, `email_notification_events`, `note_versions`, `task_activities`, `deleted_message_bodies` on a new `retention-purge` cron. Preview with `retention_purge --list` and `--dry-run`. The numbers are a product and legal call, so they're yours. The Yjs purge in genos-collab is a code change I can do |
| **MIP-822** | CodeQL cleanup | (1) Dismiss the 25 read-and-safe alerts in the GitHub UI with a reason: the task lists each. Dismiss frontend #11 only after #532 merges. (2) Pick a **body-size cap** number for notes, comments and tasks. (3) Enable GHAS on sockets or not (same decision as MIP-753). (4) Make CodeQL required once the list is empty |
| **MIP-752** | `npm install` in the frontend's Railway build | Needs a **real Railway build** before it merges (the old `npm ci` failure only shows there). Do it on a branch deploy, not production |
| **MIP-623**, **MIP-775** | Move out of this milestone | Both are post-launch by their own titles. Moving them keeps the milestone honest |
| **MIP-856** | The sockets cookie | Low. Find what sets `chat_app_cookie`, then fix or drop |

## What closing the milestone takes

Phases 1 to 5 close MIP-771, MIP-791, MIP-733, MIP-772, MIP-756, MIP-754 and
MIP-753. Phase 6 closes MIP-773. Phase 7 closes MIP-774 and MIP-729. The table
in §8 clears the rest.
