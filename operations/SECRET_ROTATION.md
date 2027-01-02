# How to rotate production secrets

The tool is `rotate` in genos-platform ([`tools/rotate`](https://github.com/genos-tech/genos-platform/tree/main/tools/rotate),
MIP-2687). The list of secrets and their dates is [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).
**Every production write needs Ken at the terminal.** The tool refuses otherwise.

## The short version

```bash
cd genos-platform
export GENOS_RAILWAY_PROJECT=<project id>      # railway status --json
tools/rotate/rotate due                        # what is due (every 90 days) or half-done
tools/rotate/rotate run NAME                   # dry run: the exact steps, nothing is written
tools/rotate/rotate run NAME -e production --apply --write-inventory
```

`--apply` shows the plan, asks for a typed sentence, then asks before each round and before each
revocation. Enter means no. Afterwards commit the changed `SECRETS_INVENTORY.md` (a branch and a PR).

## What each tier covers

| Tier | Secrets | What you do |
| --- | --- | --- |
| **A** ours, automatic | `JWT`, `FIELD_ENCRYPTION_KEYS`, `BLIND_INDEX_KEYS`, `DJANGO_SECRET_KEY`, `COLLAB_INTERNAL_SECRET`, `SOCKETS_INTERNAL_SECRET`, `FLASK_SECRET_KEY`, `OPS_HEALTH_TOKEN`, `EXTERNAL_CRON_HEARTBEAT_TOKEN`, `FILE_PURGE_TRIGGER_TOKEN`, `OPENSEARCH_APP_PASSWORD`, `OPENSEARCH_TLS`, `WEBPUSH_VAPID` | Say yes |
| **B** vendor API, your login | `GEMINI_SA_BASE64` (gcloud), `OPENAI_API_KEY` (OpenAI admin key), `RESEND_API_KEY` and `ANYMAIL_RESEND_SIGNING_SECRET` (a full-access Resend key), `GITHUB_APP_WEBHOOK_SECRET` (the App's own key) | Sign in, say yes. For OpenAI and Resend, Enter instead of the admin key means: make the key in the dashboard and paste it |
| **C** guided | `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, `CLAUDE_API_KEY`, `TAVILY_API_KEY`, `GIPHY_API_KEY`, `GEMINI_API_KEY`, `GITHUB_APP_PRIVATE_KEY`, `GITHUB_APP_CLIENT_SECRET`, `GITHUB_OAUTH_CLIENT_SECRET`, `GOOGLE_OAUTH_CLIENT_SECRET`, `PLUGIN_REPO_TOKEN` | Make the new one on the page the tool names, paste it (hidden), revoke the old one |
| **C** steps only (no value passes the tool) | `DATABASE_URL`, `PG_PASSWORD`, `REDIS_URL`, `RAILWAY_CLI_LOGIN`, `GENOS_API_KEYS`, `WARPSTREAM_KEYS` | Follow the steps; the tool records the date |

Checked on 2026-11-29 against the vendors' documentation: Stripe rolls keys in the Dashboard only;
Anthropic's Admin API lists and disables keys but cannot create one; OpenAI's admin API creates a
project **service account** with its key; Resend's API creates and deletes keys and webhooks; GitHub
changes an App's webhook secret by API. **No key-creation API was found** for Tavily, Cohere, Giphy
or a GitHub App's private key (not every page of their documentation was read).

`COHERE_API_KEY` is on no service. `OPENSEARCH_TLS` follows the certificate's expiry and
`WEBPUSH_VAPID` only a leak: both are left out of the 90 days on purpose.

## What a run does

0. **Check from this machine.** Every server the run will check is asked before anything changes. No
   answer at all refuses the run (nothing was changed); an unhealthy answer is a warning and a
   question, because a rotation can be the repair. The dry run with `-e` says the same.
1. **Prepare.** Get the new value and prove that it works with one real, free call. Nothing is set yet.
2. **Round(s).** Set it on every service that holds it, deploy those services, wait, check health, and
   ask the running api which value it loaded (`rotation_check`: fingerprints, never values).
3. **Retire.** Revoke the old value. Only now.

A wrong paste asks again. A failed round puts its variables back and deploys the same services again. Earlier rounds are always
a state production can stay in. Several names in one command share their deploys: **use one command
for many vendor keys**. Each deploy of backend-django is about a minute of API downtime (its volume).

**Crons run once when they deploy.** A keyring rotation deploys every genos-api cron three times.

**A new cron service takes its key variables as references**, never as typed or placeholder text:
`FIELD_ENCRYPTION_KEYS` and `BLIND_INDEX_KEYS` are `${{backend-django.NAME}}` (see the catalogue for the
list). A placeholder boots anyway and only fails when the cron reads a user row. `rotate check -e production`
reports a key variable that is neither a valid key nor a reference.

### The two keyrings: three rounds

`[old, new]` everywhere (all can read the new key), then `[new, old]` and `rotate_field_keys`, then
`[new]`. The first round is why no service ever meets a row it cannot read while the others are still
deploying. Run both rings in one command. The new ring goes to your password manager **before** it
goes live (`--escrow-command pbcopy` puts it on the clipboard: save it, answer yes, then clear the
clipboard with `pbcopy < /dev/null`). Keep the **old** key there too, for as long as a backup made
before the rotation exists: [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md).

### Session tokens (`JWT`)

- **First run: HS256 to RS256** (MIP-2243). Round 1 gives collab the public key and backend-django
  the pair; nothing changes. Round 2 switches signing, refuses HS256, replaces `JWT_SECRET_KEY` and
  deletes collab's `JWT_SECRET`. **Everyone signs in again once.** There is no 7-day HS256 overlap: a
  leaked `JWT_SECRET_KEY` forges sessions for as long as HS256 is accepted.
- **Later runs: nobody is signed out.** The new public key is accepted beside the old one
  (`JWT_EXTRA_PUBLIC_KEYS`), then the api signs with it. After 7 days: `rotate finish JWT -e production --apply`. With
  `--leaked` there is no overlap and everyone signs in again.
- `JWT_PRIVATE_KEY` is on **backend-django only**. Only the web api mints tokens (checked 2026-11-29),
  so the crons get a fresh `JWT_SECRET_KEY` for their boot check and no private key.

### `--leaked`

Use it when someone may know the old value. It drops every overlap that would keep trusting it:
the old RS256 public key, and the old Django key (`DJANGO_SECRET_KEY_FALLBACKS`), which would still
verify a forged step-up or OAuth state. The cost: sign-ins, and unsubscribe links already sent.

## The first production run (MIP-791 with MIP-733 and MIP-2243)

**Before the day** (agents):

1. Merged and deployed: the genos-api and genos-collab hooks (MIP-2687), then genos-platform.
2. `railway config plan` in genos-platform shows no `Delete` line.
3. `rotate check -e production` says `ok`, or each line it prints is understood.

**Before starting** (Ken, 5 minutes): `railway login`, `gcloud auth login`, `gh auth status`; the
password manager open; signed in to the dashboards below; nothing else deploying. Keep
`ops-alert-tick` mail in view. Make a temporary OpenAI admin key and a full-access Resend key, or
decide to paste those two by hand.

Every step: run the dry run (without `--apply`), read it, then run it with `--apply`. Add
`-e production --write-inventory` to each line.

| # | Command (`rotate run …`) | What you notice | Ken |
| --- | --- | --- | --- |
| 1 | `SOCKETS_INTERNAL_SECRET COLLAB_INTERNAL_SECRET FLASK_SECRET_KEY OPS_HEALTH_TOKEN EXTERNAL_CRON_HEARTBEAT_TOKEN` | About a minute of API downtime. A safe first run of the tool. Add `FILE_PURGE_TRIGGER_TOKEN` once it is set (MIP-2281) | 5 |
| 2a | `CLAUDE_API_KEY TAVILY_API_KEY GIPHY_API_KEY GEMINI_API_KEY` | Nothing. One deploy for all four | 10 |
| 2b | `STRIPE_SECRET_KEY STRIPE_WEBHOOK_SECRET` | Nothing. On its own, because rolling starts the old key's end: keep the overlap at 24 hours, put the new key in the password manager too, and end the overlap when the run is done | 6 |
| 3 | `GEMINI_SA_BASE64 OPENAI_API_KEY RESEND_API_KEY ANYMAIL_RESEND_SIGNING_SECRET GITHUB_APP_WEBHOOK_SECRET` | Nothing. The tool also names stray Google keys (MIP-733): delete them | 13 |
| 4 | `GITHUB_APP_PRIVATE_KEY GITHUB_APP_CLIENT_SECRET GITHUB_OAUTH_CLIENT_SECRET GOOGLE_OAUTH_CLIENT_SECRET` | Connects in flight | 10 |
| 5 | `FIELD_ENCRYPTION_KEYS BLIND_INDEX_KEYS --escrow-command pbcopy` | Three short API gaps. Then sign in with an existing account | 25, mostly waiting |
| 6 | `JWT DJANGO_SECRET_KEY --leaked` | **Everyone signs in again.** Then open a note and type in it, send a chat message | 10 |
| 7 | `OPENSEARCH_APP_PASSWORD OPENSEARCH_TLS` | Search is down for a few minutes. Search once afterwards | 8 |
| 8 | `WEBPUSH_VAPID` | Push stops until each browser allows it again | 4 |
| 9 | `REDIS_URL GENOS_API_KEYS WARPSTREAM_KEYS PLUGIN_REPO_TOKEN` | Steps on screen. `DATABASE_URL` was done on 2026-11-21: again only if you want it (+20) | 24 |
| 10 | `RAILWAY_CLI_LOGIN` | Last: it can sign this machine out of Railway (then its row in the app's audit log is missing, and the tool says so) | 5 |

About **2 hours** of Ken in all (the old plan was 2½ to 3), of which **about an hour is tier C**:
30 minutes of pasting (steps 2a, 2b, 4 and the plugin token) and 25 of steps without a value. Estimates, not measured.

Afterwards: revoke the temporary OpenAI admin key and the Resend full-access key; commit the
inventory; tick MIP-791, MIP-733 and MIP-2243; **remove `JWT_SECRET` from backend-collab in
genos-platform `.railway/railway.ts`** and its allowlist; watch the alert mail for an hour (a cron
broken by a key shows there).

## When it goes wrong

| The tool says | What it means | Do |
| --- | --- | --- |
| `failed_rolled_back` | The variables are what they were | Read the line after `FAILED`, fix it, run again |
| `this machine cannot check the health of …` | Nothing was changed: this machine got no answer from that server | Do what the message says (certificates of this Python, or the network), then run again |
| `could not check the health of …` | No answer after a change, so the round was undone. This is not "unhealthy" | Open the server's health address, then read the result line |
| `failed_rollback_unchecked` | The undo was made, but this machine could not ask the server afterwards | **Revoke nothing.** Open the address it names; when it answers, run again |
| `stopped_after_round_N` | Earlier rounds stand, and are safe to leave for days | Fix it, run the same command again: a keyring resumes with the same new key |
| `done_revoke_pending` | The new value is live, the old one still works | Revoke it, then `rotate finish NAME -e production --apply` |
| `done_overlap_open` | By design (`JWT`) | `rotate finish JWT -e production --apply` after 7 days |
| `THE OLD VALUE ENDS …` (Stripe) | The run failed and production is back on a key whose overlap is running out | Fix it and run it again **before the overlap ends**, pasting the key you kept |
| `An earlier run … ended without a result` | The machine died mid-run | Look at the issuer for the ids it prints, and revoke those keys by hand after this run |
| `NOT CHECKED: …` | `rotation_check` is not deployed | The old value is not revoked unless you say yes; better: deploy genos-api |
| `has nothing to finish on this machine` | The overlap was opened on another machine | Run it there, or `--leaked` to end it now (people on old tokens sign in again) |
| `failed_rollback_incomplete` | The round failed and its undo too: some services may hold the new value | **Revoke nothing.** Both values must keep working. `railway status`, look at the services it names, deploy them (`railway redeploy --service X --yes`), then run again |
| `… is not the same on every service` | A stale pasted copy | Make it a reference: `railway variables --service X --set 'NAME=${{backend-django.NAME}}' --skip-deploys`, deploy X |
| `already holds 2 keys … no record` | A half-done keyring, started on another machine | Find the new key in the password manager; `--ring-new first` or `second` (its place in the live ring) |
| `Sealed …` | Railway will not show the old value: no rollback for it | Keep the old value at hand, or unseal first. A sealed keyring is refused |
| `rotation_check is not deployed` | The api release is older than MIP-2687 | Deploy genos-api; `JWT` refuses without it |

**After the cutover nobody can sign in?** Within the run the tool has already gone back. Later, by
hand on backend-django: `JWT_SIGNING_ALGORITHM=HS256` **and** `JWT_ACCEPT_HS256=true`, and collab needs
`JWT_SECRET` = the api's `JWT_SECRET_KEY` and `JWT_ACCEPT_HS256=true`; deploy collab, then the api.

## Records

- `~/.local/state/genos-rotate/<project id>/production/audit.jsonl` on the operator's machine: one line per rotation
  (who, when, secret, outcome). Not a secret, worth keeping.
- The app's own audit trail: an `ops.command record_rotation <NAME> <outcome>` row per rotation, and a
  row for each `rotation_check` and `rotate_field_keys` ([`ALERTS.md`](ALERTS.md), MIP-2260).
- `SECRETS_INVENTORY.md`, **Last rotated**.

## Trying it without production

The tests run the real command against fakes (`tools/rotate/tests`). For a real Railway, make a
throwaway **project** (not an environment of the production project: a copy of it would hold production
values), give it services with the same names, and run with its own project and environment. Pass
`--config` with its health addresses.
