# Incident response

What to do when Genos is breached, abused or down, in the order to do it.
Written for MIP-729 on 2026-11-01. It points at the docs that hold the
detail (secrets, alerts, backups, rollback) instead of repeating them.

**Rehearsal status.** A paper tabletop with two AI-agent scenarios was run on
2026-11-29 ([`IR_DRILL_2026-11-29.md`](IR_DRILL_2026-11-29.md)); the owner's
walk-through on a local stack is still to do, so nothing here has been exercised
as a live incident. The
Postgres and media restore was rehearsed on 2026-10-19 on a copy of the dev
database ([`BACKUP_RESTORE.md`](BACKUP_RESTORE.md)), and alert drills 3 to 6
were run on 2026-11-01 ([`ALERTS.md`](ALERTS.md)). Everything else below is
reasoned from the code and docs. Where a step is untested it says so. A
yearly exercise is part of MIP-775.

---

## 1. Who does what

**The team is effectively one operator: Ken.** Ken is the incident lead, the
engineer, the person who holds every console login, the person who decides
whether to tell customers, and the person who talks to a lawyer. There is no
second person who can rotate a secret, restore the database or take Genos
offline. The break-glass procedure for that case, including how recovery codes
are to be kept offline, is
[`../compliance/BUSINESS_CONTINUITY.md`](../compliance/BUSINESS_CONTINUITY.md)
(not rehearsed; the offline copy is not confirmed yet).

| Role | Who | Notes |
| --- | --- | --- |
| Incident lead, engineer, communicator | Ken | Everything below |
| Backup operator | **None** | Accepted risk, decided 2026-11-24 (MIP-2280); looked at again when someone joins |
| Legal / privacy advisor | `TBD (operator)` | Needed for §7. Name one before you need one |
| AI coding agents | Draft fixes, read code and logs, write the incident record | They run on Ken's machine with whatever logins it holds (the `railway` and `gh` CLIs, a Genos MCP key), so they **can** reach production. Every production action still needs Ken's explicit go-ahead, and what an agent session touches ends up in a local transcript (see [`THREAT_MODEL.md`](THREAT_MODEL.md) §7) |

When Ken is unreachable, nothing here happens. Until a backup operator
exists, the realistic mitigations are the automatic ones: fail-closed boot,
throttles, key expiry, and the alert emails ([`ALERTS.md`](ALERTS.md)).

**Security contact.** Outside reporters write to the support mailbox,
`genos.support@genosai.dev`. It is published as the security contact in
`/.well-known/security.txt` (genos-frontend) and on the `/security` page, and on
the privacy page and /legal as general support. There is no separate `security@`
address and no `SECURITY.md`. Confirm the mailbox is monitored.

---

## 2. How you find out

| Signal | Source | Section |
| --- | --- | --- |
| Email `[Genos alert] …` | `ops-alert-tick` through Resend, every 5 min, to `OPS_ALERT_EMAIL` | [`ALERTS.md`](ALERTS.md) |
| A failed `uptime` run emailed by GitHub | genos-frontend's `uptime` workflow, every 10 min, from outside Railway | [`ALERTS.md`](ALERTS.md), *Uptime* |
| A vendor's mail (Railway, Stripe, a model vendor revoking a key) | The vendor | Read it the same day |
| A user, customer or researcher writes in | The support mailbox (`genos.support@genosai.dev`), named in `security.txt`; no security-only inbox | §7 |
| You notice it | Logs, a bill, a strange `SecurityEvent` | §3 |

The alert pipeline covers security alerts (`Account data exported`, `Burst of
refused requests`), failed or missed crons, 5xx bursts, OpenSearch
certificates, host health and TLS, and the domain registration. It does **not**
alert on a successful sign-in from a new place, a Railway or GitHub login, a
vendor-side key use, or an operator shell command. If Railway or Resend is
the thing that is down, the only signal is GitHub's failed-run email.

---

## 3. The first hour

Time-box it. Containment before diagnosis; evidence before anything that
destroys evidence.

**0 to 10 minutes: decide what kind of incident it is.**

1. Write the time and what you saw in a new Genos task (or a note). No
   secrets, no customer data in the text.
2. Pick the row in the table below. If two apply, do both.

| What happened | Contain with |
| --- | --- |
| A **secret** is, or may be, exposed (committed, pasted, a vendor or Railway disclosure) | §4 *Rotate*. Order matters |
| One **API key** is misused | §5.1; walk it with §5.7 |
| A **connected AI app** (OAuth) is misused or its token leaked | §5.1a; walk it with §5.7 |
| A **skill** tells agents to do harm | §5.5; walk it with §5.8 |
| One **user account** is misused or compromised | §5.2 |
| A **tenant** is the source of abuse | §5.3 (no single switch exists) |
| The **AI agent** is leaking or doing something it should not | §5.4 |
| A **console** (Railway, GitHub, Stripe, Cloudflare, email) is taken over | §4.3, then §4 |
| The data stores, code or a deploy are suspected tampered | §6 (take offline), then §8 |
| Genos is simply **down** | [`ALERTS.md`](ALERTS.md) *Uptime*, then [`ROLLBACK.md`](ROLLBACK.md) §3 |

**10 to 30 minutes: preserve, then contain.**

3. **Preserve first.** Rolling or deleting something can destroy the trail.
   Export before you change:
   - the alert and heartbeat state, and the `SecurityEvent` rows around the
     event (the two queries in [`ALERTS.md`](ALERTS.md), *Looking at the
     state* and *Security alerts* step 1). A team owner also sees their own
     team's events in Settings, **Security log**.
   - Railway logs for the affected services (`railway logs --service <name>`).
     Railway's log retention is `TBD (operator)`, so assume it is short. Once
     [`LOG_ARCHIVE_AND_STATUS_PAGE.md`](LOG_ARCHIVE_AND_STATUS_PAGE.md) is set
     up, backend-django's redacted logs of the last 90 days are also in Better
     Stack, under a different login: export from there too.
   - For a Stripe or vendor concern: the request logs, events and charges for
     the window, **before** rolling that vendor's key (closeout §1.3).
   - GitHub: the org audit log and installed apps, tokens and deploy keys
     (closeout §1.4).
4. **Contain** with the matching section below. Prefer the narrowest cut that
   works: revoke one key before deactivating a user, deactivate a user before
   taking Genos offline.
5. **If you cannot tell how far it goes, take Genos offline** (§6). A short
   outage is cheaper than a guess.

**30 to 60 minutes: scope and decide.**

6. Work out what the actor could reach. A key reaches what its owner can see
   in the key's team; a leaked `JWT_SECRET_KEY` reaches every account; a
   leaked database URL reaches everything (see the headline in
   [`THREAT_MODEL.md`](THREAT_MODEL.md)).
7. Decide whether personal data may have been exposed. If yes, start §7 now:
   the clock for the notification regimes usually starts at awareness.
8. Rotate whatever the actor could have read (§4), then restore service
   (§8). Tell the people who need to know (§7).
9. Record in the task: what happened, what you did, when, and what is still
   open. This is the document a regulator or a customer asks for.

---

## 4. Rotate a secret

**Every secret, with what a rotation breaks, is in
[`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).** The generic procedure is
its *When a secret leaks* section. The ordered path for rotating
**everything**, in four tiers (A: no user impact; B: the two keyrings; C:
disruptive, signs everyone out; D: Railway-managed and OpenSearch), is
`MIP-617_CLOSEOUT.md` §4 (that file arrives with docs #137; until it merges
it is on the `MIP-617-closeout` branch). The Postgres and Redis two-login
recipes are [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §7.1 and §7.2, and the
keyring loop is [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §3.2.

The rules that matter in a hurry, from those docs:

- Revoke at the **issuer** first for a leaked third-party key; deleting it
  from a file does not unpublish it.
- The new value must be live **before** the old one is revoked. Setting a
  Railway variable **replaces** it: for a keyring pass the whole
  comma-separated string.
- Do **not** drop the old key from `FIELD_ENCRYPTION_KEYS` or
  `BLIND_INDEX_KEYS` before `rotate_field_keys` reports nothing left; dropping
  early makes data unreadable and makes every account unfindable.
- Rotate **after** alerting works, so a broken keyring tells someone
  (`ops-alert-tick` exists and runs since 2026-11-01).
- Fill in **Last rotated** in `SECRETS_INVENTORY.md`.

### 4.1 Route by what leaked

| If this leaked… | Deactivating users helps? | What cuts it off |
| --- | --- | --- |
| `JWT_SECRET_KEY` (or collab's `JWT_SECRET`) | **No.** The attacker can forge a valid token for any user | Tier C: rotate on backend-django, every cron and collab **together**. Signs everyone out |
| `FIELD_ENCRYPTION_KEYS` / `BLIND_INDEX_KEYS` | No | Tier B, in order. A leaked key plus a leaked dump decrypts PII; rotating protects **future** dumps only, so also treat past dumps as exposed |
| `DATABASE_URL` / `PG_PASSWORD` | No | Tier D, two-login recipe. Check for pasted copies of the URL first |
| `OPENSEARCH_APP_PASSWORD` / TLS material | No | Tier D |
| A user's `gnos_…` API key | Revoking it (§5.1) | §5.1 |
| A connected app's OAuth token | Yes, but narrower: end the connection | §5.1a |
| `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` | n/a | Tier A. Export Stripe logs **first** |
| An LLM, search or email vendor key | n/a | Tier A. Revoke at the vendor, check its usage log for the window |
| `COLLAB_INTERNAL_SECRET`, `OPS_HEALTH_TOKEN`, `FLASK_SECRET_KEY` | n/a | Tier A |
| A Railway member's login, or Railway itself | n/a | §4.3, then rotate everything the console could read |
| The `genos-tech` GitHub org | n/a | §4.3 and treat the build pipeline as untrusted (§8.3) |

### 4.2 A user's OAuth tokens

Users' stored GitHub and Google tokens are Fernet-encrypted. GitHub's
"connect" asks for the `repo` scope, so a leaked token reaches the user's
private repositories (`origin/services/oauth/github.py`). If those tokens may
be exposed, the fix is on the issuer's side too: revoke the OAuth App's
grants in GitHub, and rotate `GITHUB_OAUTH_CLIENT_SECRET` /
`GOOGLE_OAUTH_CLIENT_SECRET` (Tier C). A user disconnecting an account deletes
the row (`oauth_views.py`, `ConnectedAccount`).

### 4.3 A console is taken over

Do this before any rotation, because anything you rotate into a console the
attacker still reaches is read again (closeout §1, MIP-791 step 0):

1. Email account first (it resets everything else), then Railway, GitHub,
   Stripe, Cloudflare, the registrar, Resend, vendors.
2. For each: change the password, turn on MFA (passkey or hardware key if
   offered), sign out all sessions, revoke API tokens, review members.
3. Railway: remove members who do not need access; every member reads every
   variable. Revoke tokens and CLI sessions.
4. GitHub: audit log, installed apps, authorized OAuth apps, deploy keys,
   personal access tokens, Actions secrets.
5. Then rotate (§4).

---

## 5. Cut off a key, a user, a tenant, the agent

Django's admin is **disabled** (`apis/urls.py`), so every command below runs
inside the container, from the laptop with the `railway` CLI:
`railway ssh --service backend-django "python manage.py <command> …"`
(and `… manage.py shell -c \"…\"` where there is no command, as
[`ALERTS.md`](ALERTS.md) does). What can be done from a phone is §5.6.

**How a step below is marked.** *Run 2026-11-29* means it was run on a local
database against genos-api `main` plus the pull requests named, not on
production. *Untested* means read in the code or the docs only. *After PR n*
means the command exists only once that pull request is merged and deployed
(all four below were merged by 2026-11-29; whether they are deployed was not
checked):

| Mark | Pull request |
| --- | --- |
| after #1414 | [genos-api #1414](https://github.com/genos-tech/genos-api/pull/1414): `operator_cutoff mcp-connection`, `team-connections`, `--show` |
| after #1418 | [genos-api #1418](https://github.com/genos-tech/genos-api/pull/1418): `operator_access_report` |
| after #1416 | [genos-api #1416](https://github.com/genos-tech/genos-api/pull/1416): alerts on reading under the plan limits |
| after #1415 | [genos-api #1415](https://github.com/genos-tech/genos-api/pull/1415): the operator is told about held, reported and hidden skills |

### 5.1 An API key (`gnos_…`)

Mechanism: `ApiKey.revoke()` in `origin/models/common/api_key_models.py`. A
revoked key is refused on its **next request**; revocation is read from the
database on every request, never cached
(`origin/views/common/api_key_auth.py`, [`PUBLIC_API.md`](PUBLIC_API.md) §2).
A key authenticates only under `/api/public/` (including MCP), never on the
app's own endpoints (MIP-718).

- **Its owner:** Settings, **API keys**, or `DELETE /api/v2/api-keys/<id>/`
  with a session JWT.
- **A team owner, for any team key:** `DELETE /api/v2/team/api-keys/<id>/?team_id=<uuid>`.
- **Operator, one key, with an audit row** (genos-api #464, MIP-865; *run
  2026-11-29*, a revoked key got 401 on its next call):
  `python manage.py operator_cutoff api-key <key_id_or_prefix> --reason "<why>"`
  (add `--dry-run` first to see what it would do). It takes the key id or the
  display prefix (`gnos_ab12cd`); a full key pasted by mistake is not looked
  up or echoed. It writes one `SecurityEvent` (source `operator`) with your
  reason, and a second run says "already revoked" without a second event.
- **Look first, without changing anything** (after #1414; *run 2026-11-29*):
  the same command with `--show` prints the owner id, team, scope, last use and
  the addresses in the security log. The look is audited.
- **Operator, one key, shell fallback** (when the command cannot be used;
  writes no audit row, so note the time; verbatim from [`ALERTS.md`](ALERTS.md)):
  `from origin.models.common.api_key_models import ApiKey; ApiKey.objects.get(id="<id>").revoke()`
- **All of one person's keys:** deactivate the person (§5.2). The
  authenticator refuses every key of an inactive or deleted user. This does
  not stamp the keys as revoked, so the key list still shows them live; the
  account-deletion code does both (`origin/services/account_deletion.py`).
- **All of one team's keys:** `python manage.py operator_cutoff team-keys
  <team_id> --reason "<why>"` (genos-api #464). It reuses
  `revoke_team_api_keys` once per key holder, leaves personal tokens and other
  teams' keys alone, and writes an audit row per target.
- **All keys on the install:** there is still no bulk command. Use the switch
  in §5.4 (`PUBLIC_API_DISABLED`) or the cut in §6: keys work only through
  backend-django.
- **Finding the key:** the alert gives `key:<id>`. `SecurityEvent` rows with
  `api_key_id` show its use (`api_key.used`, `api_key.rejected`).
- A key made before MIP-718 may have no expiry; Settings, **Developer**
  labels those "Never expires — replace it".

### 5.1a A connected AI app (OAuth)

A connected app is not a `gnos_` key: revoking keys does nothing to it. Ending
the **connection** makes its next call 401 and deletes its tokens, refresh
token and pending codes. The person can approve the app again later, so also
tell them not to, if the app itself is the problem
([`MCP_OAUTH_RUNBOOK.md`](MCP_OAUTH_RUNBOOK.md) §5 for ending one client
everywhere).

- **Its owner:** Settings, **Developer**, **Connected apps**, disconnect. Works
  from a phone. *Untested here.*
- **Operator, one connection** (after #1414; *run 2026-11-29*):
  `python manage.py operator_cutoff mcp-connection <connection_id> --reason "<why>"`
  (`--dry-run` first; `--show` to look without changing anything). The id is
  the `target_id` of `mcp.connected` / `mcp.used` rows in the security log, and
  the alert gives `oauth:<id>`.
- **Operator, every app that can use a team** (after #1414; *run 2026-11-29*
  on a team with none left; the ending itself is covered by tests only):
  `python manage.py operator_cutoff team-connections <team_id> --reason "<why>"`.
  A connection that also grants other teams is ended **whole**, and the output
  says how many.
- **All of one person's:** deactivate the person (§5.2).
- **Every connected app at once:** `MCP_DISABLED=true` (§5.4) stops MCP for
  everybody, keys included. `MCP_OAUTH_ENABLED` off pauses OAuth only; tokens
  that are still valid work again when it is back on.

### 5.2 A user

Mechanism: `CustomUser.is_active = False`. It is re-checked on every
authenticated request, so all sessions on all devices die at once, the user's
API keys are refused (logged as `account_inactive`), and Google/GitHub
sign-in is refused (`origin/views/common/oauth_views.py`). Existing refresh
tokens stop working too ([`AUTH_SECURITY_PLAN.md`](AUTH_SECURITY_PLAN.md)
§2.3).

**With an audit row** (genos-api #464, MIP-865):

```
python manage.py operator_cutoff user <user_id> --reason "<why>" [--dry-run]
```

It sets `is_active=False`, blacklists the user's unexpired refresh tokens and
revokes their live API keys, and writes one `SecurityEvent` (source
`operator`; the metadata holds your reason and ids, never a plaintext email).
The action and its audit row share one transaction: **if the audit row cannot
be written, the cut-off is rolled back and the command fails.** If you would
rather the cut-off win during an incident, use the shell fallback and note the
time. The operator name it records is the container's OS user, which on
Railway is often `root`: put who you are in `--reason`.

**Shell fallback** (when `operator_cutoff` cannot be used; the audit records
only that a shell was open), verbatim
from [`ALERTS.md`](ALERTS.md):

```
from origin.models.common.user_models import CustomUser; CustomUser.objects.filter(id="<id>").update(is_active=False)
```

Restore with `is_active=True`, **after** the person has reset their password
(a password reset evicts every other session, api #207). Consequences to
check before you deactivate:

- The person is cut off from **all** their teams, not just the affected one.
- Collab: an open editor is re-asked every 60 s with the user's token and is
  closed on refusal (`genos-collab/access.js`).
- Sockets: every event forwards the token to the api, so the next event is
  refused. Whether an already-open Socket.IO connection keeps receiving room
  broadcasts until it drops is `TBD` (not verified; test it on the local
  stack).
- The shell fallback writes only that a shell was open (`ops.shell_opened` /
  `ops.shell_closed`, MIP-2260), not what it did; `operator_cutoff` records the
  action and its target.
  Either way, note the time in the incident record.
- **Someone lost their phone and recovery codes (two-step verification):** not a
  cut-off. Follow [`MFA_LOST_DEVICE_RUNBOOK.md`](MFA_LOST_DEVICE_RUNBOOK.md): prove
  identity first, then `operator_mfa_reset` (audited).

Other levers on one user:

- **Force a sign-out without deactivating:** a password reset (tokens are
  bound to the password hash, `CHECK_REVOKE_TOKEN`). The user, or you through
  the reset flow, can do it. Since 2026-11-14 (api #823) the reset also ends every
  connected AI app and revokes every API key of that person; they reconnect or create
  new ones afterwards. Where passkeys are on (`PASSKEYS_ENABLED`), a reset does
  **not** remove them (only those added in the previous 7 days are paused), and
  an older one still signs in with no code. For a taken-over account, have the
  owner remove every passkey they do not recognise in Settings → Security →
  Passkeys ([`AUTH_SECURITY_PLAN.md`](AUTH_SECURITY_PLAN.md) §4.8). To contain it
  before they can, cut the account off (a deactivated account is refused passkey
  sign-in too). The operator removal (`operator_mfa_reset --passkeys`) also turns
  two-step verification off.
- **Delete the account:** `origin/services/account_deletion.py` (soft-delete
  and anonymise; `AccountDeletionView`). Irreversible; for erasure requests,
  **not** for containment. It does not reach PostHog: a person who used the
  signed-in app stays there (user id, team id, role, page paths) until you
  delete them by hand. For an erasure request, open the PostHog project, find
  the person by the user id from the deleted account (the id still exists in
  our database, the email does not), choose Delete person and tick "delete
  events too". Do this in the same sitting as the account deletion and write
  the date on the request. No code does it yet (MIP-1794: a server-side delete
  needs a new production secret, so it waits for a decision).
- **Sign everyone out:** rotate `JWT_SECRET_KEY` (§4.1).

### 5.3 A tenant (team)

**No tenant cut-off exists.** There is no team suspend flag, no team
kill-switch, no operator command and no admin console. `TeamMaster.is_deleted`
exists, and some guards read it (`require_team_member` and
`require_team_member_or_response` in `scope_guards.py`, the API-key and
webhook views refuse a soft-deleted team). But `is_team_member` does not read
it, and nobody has checked that every endpoint goes through a guard that does.
The only code found that sets it on a team is account deletion, for a team
whose last member left. Do not treat soft-deleting a team row as a tested
tenant cut-off.

The composite that works with today's mechanisms (untested as a whole; do
the steps one at a time and check each):

1. **Members:** deactivate each member (§5.2). A member who also belongs to
   another team loses that one too. List members from the `TeamMembers`
   rows (`attendee`, `is_deleted=False`) or the team roster in the app.
2. **Team API keys:** revoke every live key bound to the team (§5.1; the team
   owner's endpoint lists them). `revoke_team_api_keys(team_id, user_id)` in
   `origin/services/team_membership.py` revokes one member's keys for one
   team. Connected AI apps are separate (after #1414):
   `operator_cutoff team-connections <team_id>` (§5.1a).
3. **Outbound webhooks:** there is no command and no switch, only a shell
   (*run 2026-11-29*, on a local database), so `webhook-deliver` stops sending
   the team's content out:

   ```
   railway ssh --service backend-django "python manage.py shell -c \"
   from origin.models.common.webhook_models import WebhookEndpoint as W
   print(W.objects.filter(team_id='<team_id>', is_active=True).update(is_active=False))
   \""
   ```

   It prints how many it switched off. It writes no `SecurityEvent`, so note
   the time. The team's owner can also delete a webhook in Settings.
4. **Connected accounts and GitHub hooks:** the team's members' OAuth
   connections and registered GitHub webhooks stay until removed; see §4.2.
5. **Invites:** pending invites to the team remain valid (`TBD`: no revoke
   command found).

File a task for a real suspend switch (it would be one flag read by
`scope_guards`, the API-key authenticator and the sockets and collab checks).

### 5.4 The AI agent and MCP

| Lever | Effect | How |
| --- | --- | --- |
| `AI_AGENT_KILL_SWITCH=true` | New agent asks are refused (503); in-flight runs finish | Set on backend-django, redeploy (`apis/settings.py`) |
| `AGENT_DISABLED_TOOLS=<names>` | Hides named tools from new model turns, e.g. `search_web,create_task` | [`ROLLBACK.md`](ROLLBACK.md) §1 (use the Railway lines; the GCP ones are stale) |
| Revoke the MCP/REST key | Cuts one outside agent | §5.1 |
| Read-scope the keys | A read key cannot write | Mint a new read key; revoke the write key |
| `PUBLIC_API_DISABLED=true` / `MCP_DISABLED=true` | Turns off all API-key access (REST v1 and MCP), or MCP only, connected apps included. Answers 503 **before** any key lookup, so good, bad and missing keys get the same answer. Default off. Any value other than empty, `0`, `false`, `no` or `off` turns it on, so a typo shuts the surface rather than leaving it open (genos-api #464, MIP-865) | Set on backend-django and **restart or redeploy**: the environment is read at process start. *Run 2026-11-29* for `MCP_DISABLED` (503) on a local server |
| `search_web` only | Stops the Tavily exfiltration path | `AGENT_DISABLED_TOOLS=search_web`, or revoke `TAVILY_API_KEY` |

---

### 5.5 A harmful skill

A skill is text an agent follows. Genos cannot see or stop what a member's own
AI app does with it, so act on the skill and tell the people who ran it.

- **The queue** (*run 2026-11-29*): `python manage.py skills_moderate` lists
  held, hidden and taken-down skills. After #1415 it also lists any skill
  with an open report and prints how many staff accounts can decide, and a
  report, hold or auto-hide mails an alert.
- **Look** (*run 2026-11-29*): `skills_moderate --show <skill_id>` prints the
  text readers get, the scan result and the reports.
- **Take it down** (*run 2026-11-29*, dry run then apply):
  `skills_moderate --takedown <skill_id> --harmful --reason "<sentence the author sees>" --operator <staff username>`,
  then the same with `--apply`. Without `--apply` nothing is written.
  `--harmful` also makes copies taken earlier ask their owner to confirm
  before they run; without it copies are untouched.
- **A decision needs an active staff account.** Whether production has one is
  **not checked**; check it before you need it (the queue prints the count
  after #1415).
- **Hide every public skill at once:** `GENOS_SKILLS_PUBLIC=false` on
  backend-django, then redeploy. It does **not** hide team skills or copies.
  *Untested here.*
- **A skill from a compromised teammate:** cut the account off first (§5.2).
- **A new public skill waits first** (MIP-2665): each one's first public
  version from a non-official author is held for you even with a clean scan
  ([ALERTS.md, First public versions](ALERTS.md#first-public-versions)). It
  does not cover later versions. This wait holds the Hub listing only: a team
  that had the skill keeps running it (MIP-2676), so to stop one at once, take
  it down.
- **Put it back, or release a held one:** `skills_moderate --restore <skill_id> --operator <staff> --apply`.
  *Untested here.*
- **Who ran it:** installs have rows; runs in a member's own AI app are not
  recorded per skill ([MIP-2644](https://genosai.dev/workspace/tasks/project/1/task/3748)).

### 5.6 From a phone, or only from the laptop

| Phone is enough | Needs the laptop with the `railway` CLI |
| --- | --- |
| The Railway dashboard, backend-django variables: `MCP_DISABLED`, `PUBLIC_API_DISABLED`, `AI_AGENT_KILL_SWITCH`, `GENOS_SKILLS_PUBLIC` (each takes effect on redeploy). *Untested from a phone* | `operator_cutoff`, `operator_access_report`, `skills_moderate`, any shell |
| The owner's own Settings: revoke an API key, disconnect a connected app, delete a webhook | Switching a team's webhooks off without the owner (§5.3) |
| Reading the alert email | Reading the security log or the agent call log |

If the laptop is out of reach, the only cut for somebody else's key or app is
the switch for everybody (`MCP_DISABLED` or `PUBLIC_API_DISABLED`), or asking
its owner.

### 5.7 Playbook: a stolen key or app reading over MCP

Scenario A of [`IR_DRILL_2026-11-29.md`](IR_DRILL_2026-11-29.md). Times are
targets, not measurements.

1. **Notice.** The mail `[Genos alert] Unusual read volume …` names
   `key:<id>` or `oauth:<id>` (after #1416 it also fires below the plan
   limits and at the daily limit; before it, reading at the limit raises
   nothing). A member may write first. The daily plan limit resets at 00:00
   UTC (09:00 in Japan), so an unstopped key reads again every day.
2. **Look** (after #1414): `operator_cutoff api-key <id> --reason "<why>" --show`
   or `… mcp-connection <id> … --show`: owner, teams, last use, addresses.
3. **Cut** (§5.1 or §5.1a), `--dry-run` first. If in doubt whether the whole
   account is taken, §5.2 instead.
4. **Check** the cut: the security log shows `api_key.rejected` or
   `mcp.rejected` if it is tried again.
5. **Preserve and scope** (after #1418; *run 2026-11-29*):

   ```
   python manage.py operator_access_report api-key <id> --reason "<why>" --since 2026-11-28T15:00
   python manage.py operator_access_report mcp-connection <id> --reason "<why>" --since …
   ```

   Times are UTC; the default window is the last 7 days. It prints counts by
   hour, tool and outcome, the item ids recorded, the security-log rows and the
   addresses, and ends with what it cannot tell. Save the output with the
   incident record. Before that pull request: `api_key.used` rows give
   addresses and hours; the person's `AgentCall` rows give tools and some ids.

   **What stays unknown, always:** REST v1 reads leave no per-request record;
   a list or search call records no ids of what it returned; a call records at
   most 10 ids; search text and results are never stored. So unless the rows
   show otherwise, **assume everything the key's owner could see was read.**
6. **Look wider:** other keys and apps of the same person (a password reset
   ends all of them), and `alert.forbidden_burst` / `alert.write_volume` rows.
   Writes can be undone from task and note history.
7. **Decide and tell** (§7).

### 5.8 Playbook: a harmful skill

Scenario B of the drill.

1. **Notice.** After #1415 a hold, report or auto-hide mails an alert.
   Before it, only a member writing to support, or running the queue by hand.
2. **Read it** (`skills_moderate --show <id>`). Treat its text as data: do not
   paste it into an AI agent that has tools.
3. **Stop it** (§5.5): take it down with `--harmful`. If you do not yet know
   which skill, or several are bad, `GENOS_SKILLS_PUBLIC=false`.
4. **The author:** if the account looks compromised or hostile, §5.2.
5. **The destination it names:** if it is a Genos webhook, §5.3 step 3.
   Anything a member's own AI app sent from their machine is outside Genos's
   sight.
6. **Scope:** who installed it; copies made before the takedown. Tell those
   people what the text asked for (§7).

---

## 6. Take Genos offline, fast

**There is no maintenance page.** Stopping a service shows Railway's own
error to users; the frontend cannot show a notice because it is the thing you
may need to stop. There is also no in-app banner, and the public status page (Better Stack, [`LOG_ARCHIVE_AND_STATUS_PAGE.md`](LOG_ARCHIVE_AND_STATUS_PAGE.md) §4) exists only once Ken has created it: post the incident there first. All
three are gaps ([`THREAT_MODEL.md`](THREAT_MODEL.md) §10).

**Keep running** so the data stays intact and restore is quick: `Postgres`,
`Redis`, `opensearch`, and `ops-alert-tick` (it is how you hear about the
rest). Do **not** run `railway config apply` during an incident; it
redeploys the cron services from `.railway/railway.ts`.

Export the logs you need first (§3 step 3); stopping a service may take its
logs with it.

**Order**, and why (commands from [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md),
*Stopping and restarting services*):

| # | Service | Why this position |
| --- | --- | --- |
| 1 | `backend-django` | Everything goes through it: the app API, the public API and **MCP**, media, billing webhooks. Collab fails closed and sockets forward to it, so both stop being useful the moment it is down |
| 2 | The cron services that **send content out or spend money**: `webhook-deliver`, `email-notify`, `reminder-tick`, `opensearch-reindexer`, `agent-judge-sampler` | They hold their own database access and variables and keep running without the web service. If the leak is by webhook, email or push, these are the leak |
| 3 | `backend-collab` | Holds `PG_PASSWORD` and writes `yjs_documents` directly |
| 4 | `backend-flask` | Real-time chat; has no data store but receives live connections |
| 5 | `frontend` | Static. Stop last, or leave it up if a broken-looking app is better than a Railway error |

```bash
railway down --service backend-django --yes
# then each service in the table
```

`railway down` removes the service's latest deployment. Pausing the whole
project is the documented way to keep variables, domains and data; for `down`
alone, `TBD`: check in the dashboard that the variables are still there.
**Untested on the cron services**: after stopping one, confirm in the
dashboard that it shows no active deployment and that no run starts at its
next schedule.

**The nuclear option:** Dashboard, **Project Settings, Danger Zone, Pause
Project** stops everything, including `ops-alert-tick` and the databases. Only the GitHub `uptime` probe will then tell you anything, and
it will report every host down. Resume from the same screen.

**Bring it back** (§8): databases first, then `opensearch`, `backend-django`,
the crons, `backend-collab`, `backend-flask`, `frontend`
(`railway redeploy --service <name> --yes`). Confirm
`https://api.genosai.dev/api/v2/health/` answers 200 and the `uptime` probe
passes.

To stop **new sign-ups or logins without** an outage there is no flag. The
throttles are the only brake.

---

## 7. Breach notification and telling customers

**Status: not decided. Legal review is `TBD (operator)`.** This section is a
sequence of questions, not legal advice, and it states **no deadline** because
none was verified.

### 7.1 Decide whether personal data was involved

Personal data in Genos: users' email, location and bio
(encrypted columns), names, and everything people write in chats, tasks,
notes and files (plaintext). Billing identity sits with Stripe. If the actor
could read any of it, assume yes until the scope work in §3 says otherwise.
A leaked key *plus* a dump matters more than a key alone, because the keys
decrypt the PII columns.

### 7.2 Regimes that may apply

Listed so a lawyer can confirm; not a determination. Applicability depends
on where the affected people are and what Genos is to each customer.

- **GDPR / UK GDPR** if any affected person is in the EU or UK.
- **Japan's APPI** (Genos has a Japanese UI and Japanese-language marketing).
- **US state breach-notification laws** if any affected person is in a US state.
- **Contract terms** with customers or vendors (`TBD`: no customer contract
  or DPA is stored in this repo).
- **Card-brand / processor rules**: Genos does not store card numbers
  (Stripe does).

For each: whether Genos is a controller or a processor for the affected data
(for a team's content it is plausibly a processor), who must be told, how
fast, and what the notice must contain are all **`TBD (legal review)`**.

### 7.3 Telling people

What exists: Resend for transactional mail. The recipients' emails are
encrypted in Postgres; the cron and send code reads them through the model.
What does **not** exist: a broadcast command (the management commands list
has none), a status page, an in-app banner, a published security contact,
a customer list outside the database.

So today telling users means writing a one-off script that uses
`origin/services/email.py`, reviewed by a second pair of eyes (an AI agent
can draft it; Ken runs it), after the wording is agreed. Draft the template
**now**, not during an incident:

1. What happened, in plain words, and when it was found.
2. What data was involved, and what was not.
3. What Genos has done (keys rotated, access cut off).
4. What the person should do (reset password, check connected apps).
5. A contact address: **open decision** (MIP-729). Do not invent one.

Tell users only what is verified. If scope is unknown, say that, and say
when the next update comes.

### 7.4 Who else

| Who | When | How |
| --- | --- | --- |
| Railway | The platform is the cause or may be | Support through the dashboard; status at status.railway.com |
| Stripe, Resend, an LLM vendor | Their key or account is involved | Their dashboard / support; revoke the key first |
| GitHub | Org or token compromise | Org security settings, audit log |
| Affected teams' owners | Their tenant's data is involved | Email, once wording is agreed |
| Regulators | Per §7.2 | `TBD (legal review)` |

---

## 8. Restore service

### 8.1 Roll back a bad deploy

Dashboard, `backend-django`, **Deployments**, the previous good one,
**Redeploy** ([`ROLLBACK.md`](ROLLBACK.md) §3). A rollback does not undo a
migration. Durable fix: revert the PR (§4 there). The GCP/Cloud Run sections
of `ROLLBACK.md` describe an environment that is paused; ignore them.

### 8.2 Restore data

[`BACKUP_RESTORE.md`](BACKUP_RESTORE.md): take a dump §2.2, restore §2.3,
verify §2.4, replace production's data §2.5, media §3, then `media_check` §4.
Rules that bite:

- Restore into the **same Postgres major version or newer** (§2.1).
- A restored dump is unreadable without both keyrings
  (`FIELD_ENCRYPTION_KEYS`, `BLIND_INDEX_KEYS`) and nobody can sign in without
  the blind-index key. **They are not yet escrowed offline** (MIP-773).
- OpenSearch is derived; rebuild with `opensearch_reindex`
  ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §7).
- **There is no backup outside Railway** (MIP-773, Blocked on a location
  decision). Railway's own backups are daily and weekly (`BACKUP_RESTORE.md` §6). If Railway is the
  incident, there may be nothing to restore from. This is the largest
  recovery gap.
- After restoring, no sessions need re-issuing unless `JWT_SECRET_KEY` was
  rotated. After a **compromise**, restore does not undo the leak: rotate
  (§4) before reopening.

### 8.3 After a pipeline or source compromise

If the GitHub org or a deploy credential was involved, do not redeploy
`main` as is: review the diff since the last known-good commit, rotate the
secrets the build could read, then redeploy.

### 8.4 Reopen

1. Containment done and rotation complete for what the actor could read.
2. Health green, `uptime` passes, the next `ops-alert-tick` is clean.
3. Sign in with an existing account, send a message, open a note.
4. Write the closing record (§3 step 9) and file a follow-up task for every
   gap you hit. Update [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md) and
   [`ASSET_INVENTORY.md`](ASSET_INVENTORY.md).

---

## 9. Gaps this runbook exposes

Each is a missing mechanism, not missing prose. None is tracked unless a MIP
number is given.

| Gap | Tracked |
| --- | --- |
| A second operator (accepted risk) and a confirmed offline copy of recovery codes | MIP-2280 |
| A separate security address and a `SECURITY.md` (`security.txt` and the `/security` page exist) | No |
| A maintenance page, status page and in-app banner | No |
| A tenant suspend switch | MIP-865 part 2, **deliberately not built**: team access is checked in about 130 places, and a flag read by only some of them would give false confidence. Needs a sweep test over every route first |
| A single MCP off switch | MIP-865 (genos-api #464: `PUBLIC_API_DISABLED`, `MCP_DISABLED`) |
| A command to switch off a team's webhooks | No |
| A bulk "revoke every API key" command | MIP-865 (#464 has `team-keys` per team; there is still no install-wide command) |
| A broadcast email path with a vetted template | No |
| Audit rows for operator actions | Done: `ops.command` and `ops.shell_*` rows for every production command, shell and inline script (MIP-2260). What was typed inside a shell is still not recorded |
| An off-Railway backup and escrowed keys | MIP-773 |
| MFA recorded per console | MIP-2645 (MIP-771 closed without a per-account record) |
| An incident exercise | MIP-775 (yearly). First paper run 2026-11-29 ([`IR_DRILL_2026-11-29.md`](IR_DRILL_2026-11-29.md)); the owner's walk-through is still to do (MIP-2262) |
