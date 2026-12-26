# Secrets inventory

Every credential production depends on: its name, where it lives, who owns
it, and what a rotation breaks. **Names only. Never put a value in this file,
in a PR, or in a task comment.**

Production runs only on Railway (see [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md)).
GCP isn't used; the `GCP_*` docs and `genos-platform/infra/gcp` describe a
deployment that doesn't exist.

Keep the **Last rotated** column current. "Unknown" means nobody recorded it,
so treat that secret as never rotated. Start the cell with the date (`YYYY-MM-DD`).

Rotate with the `rotate` CLI: [`SECRET_ROTATION.md`](SECRET_ROTATION.md). It reads this file: the names
in the first cell of a row (those in brackets are aliases) and the date. `rotate due` lists what is
older than 90 days, `rotate run … --write-inventory` sets the date, and `rotate check` fails when a
name is here and not in its catalogue, or the other way round.

## Shared between services

A rotation here has to land on every service in the row at once. A mismatch
fails auth between services, not at boot.

| Name | Services | Protects | Owner | Last rotated | A rotation breaks |
| --- | --- | --- | --- | --- | --- |
| `JWT_SECRET_KEY` (collab: `JWT_SECRET`) | backend-django, every genos-api cron, backend-collab | Signs every access and refresh token, and verifies the collab handshake. After the MIP-2243 cutover it signs nothing: the api and its crons keep a fresh random value because the boot check asks for one, and collab's `JWT_SECRET` is deleted. backend-flask doesn't hold it (MIP-621): it forwards each token to the api | Ken | 2026-11-29 (`rotate`) | Every session: everyone is signed out. Redeploy the three together. |
| `JWT_PRIVATE_KEY` (MIP-2243) | backend-django **only**: no cron mints a token (checked 2026-11-29). **Never collab** | RS256 private key (PEM): signs every access and refresh token once `JWT_SIGNING_ALGORITHM=RS256`. The only secret that can mint a session | Ken | 2026-12-24 (`rotate`) | Nothing with `rotate run JWT` (the old public key keeps verifying for 7 days through `JWT_EXTRA_PUBLIC_KEYS`, then `rotate finish JWT`). Replaced alone: every session |
| `JWT_PUBLIC_KEY` (MIP-2243) | backend-django, backend-collab | RS256 public key (PEM, not secret): lets a service VERIFY a token and never mint one. The api derives it from the private key when unset | Ken | 2026-12-24 (`rotate`) | Nothing by itself: a service without it refuses RS256 tokens, so set it on collab before the api signs RS256 |
| `JWT_SIGNING_ALGORITHM`, `JWT_ACCEPT_HS256`, `JWT_KEY_ID`, `JWT_EXTRA_PUBLIC_KEYS` (MIP-2243, MIP-2687) | backend-django (collab reads `JWT_ACCEPT_HS256` and `JWT_EXTRA_PUBLIC_KEYS` too) | Not secrets: the switches, and public keys that only verify during a rotation. `HS256` default (nothing changes); `RS256` signs with the private key; `JWT_ACCEPT_HS256=false` ends the transition window and refuses every HS256 token, forged or real | Ken | n/a | See AUTH_SECURITY_PLAN §3.3 for the order |
| `COLLAB_INTERNAL_SECRET` | backend-django, backend-collab | Signs the api's body push to collab (RAILWAY_DEPLOY §4.3), and nothing else. Must differ from `JWT_SECRET_KEY` | Ken | 2026-11-29 (`rotate`) | Body pushes until both services match again: the body still saves, but an open editor keeps its old copy |
| `SOCKETS_INTERNAL_SECRET` | backend-django, backend-flask | Signs the api's task-comment push to sockets (RAILWAY_DEPLOY §4.3, MIP-1336), and nothing else. Must differ from `JWT_SECRET_KEY` and `COLLAB_INTERNAL_SECRET` | Ken | 2026-11-29 (`rotate`) | The live update of comments written by the agent / MCP / REST (the comment is still saved; the open task shows it after a reload) until both services match again |
| `FILE_PURGE_TRIGGER_TOKEN` (MIP-2281) | backend-django, the `file-purge` cron (as a reference to backend-django's) | Bearer token for `api/v2/internal/file-purge/`, the cron's one call ([`FILE_PURGE.md`](FILE_PURGE.md)). It signs and decrypts nothing. Unset or under 32 characters refuses every call. **Tier A**: our own, rotated by the `rotate` CLI (MIP-2687) | Ken | n/a (added by MIP-2281) | Only the daily purge call (404) until both services have the new value; nothing a member sees |
| `DATABASE_URL` | backend-django, every genos-api cron | Postgres. The URL is Railway's reference variable | Railway | 2026-11-21 (MIP-1796: the plain change in BACKUP_RESTORE §7, no second login) | Every **new** connection until each service redeploys: open connections keep working, reconnects fail. A reference variable reaches a service at its next deploy, not at runtime. Rotate with two overlapping logins: [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §7.1 |
| `PG_PASSWORD` (MIP-3859) | backend-collab, and `collab-orphan-sweep` as a reference to it | The note server's own database login, `genos_collab`: its two tables, and the few columns that tell whether a document's note or task still exists (genos-collab `ownLogin.js`) | Ken | 2026-12-25 (made) | Notes cannot be opened or saved until the variable has the new value: about half a minute. Run `node ownLogin.js` as the database owner with the new password, then set the variable. The way back is `PG_USER` and `PG_PASSWORD` as references to Postgres |
| `REDIS_URL` | backend-django, crons that rate-limit or lock | Redis | Railway | 2026-11-29 (`rotate`) | Caching (harmless) and **sign-in**, which refuses while Redis is unreachable (MIP-724). Redis can hold the old and new password at once: [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §7.2 |
| `OPS_HEALTH_TOKEN` | backend-django, and genos-frontend's Actions secret of the same name | Bearer token for `api/v2/health/alerting/`, which the `uptime` workflow polls to check that alerts are still being sent (RAILWAY_DEPLOY §4.20). Without it the endpoint answers 404. It signs nothing | Ken | 2026-11-29 (`rotate`) | One failed `uptime` run (`answered 404`) until both sides match again. If it's unset on backend-django, the endpoint stays dark and the tick soon alerts that the probe went silent |
| `EXTERNAL_CRON_HEARTBEAT_TOKEN` | backend-django, collab-orphan-sweep | Bearer token a cron outside the api uses to report its heartbeat (`api/v2/health/cron/<name>/`, [`COLLAB_ORPHAN_SWEEP.md`](COLLAB_ORPHAN_SWEEP.md)). It signs nothing | Ken | 2026-11-29 (`rotate`) | One heartbeat until both services match again; the watchdog alerts only if it stays broken |

## genos-api (backend-django and its crons)

| Name | Protects | Owner | Last rotated | A rotation breaks |
| --- | --- | --- | --- | --- |
| `DJANGO_SECRET_KEY` (its verify-only past: `DJANGO_SECRET_KEY_FALLBACKS`, backend-django) | Django signing: OAuth `state`, email unsubscribe links, two-factor and step-up tokens, and the renewal tokens of the phone app (MIP-3484) | Ken | 2026-11-29 (`rotate`) | In-flight OAuth and two-factor sign-ins. Unsubscribe links already sent keep working through the fallback, which a leaked key must not get (`--leaked`). Reset, invite and verification tokens are stored as hashes, so they survive; signed-in phones stay signed in through the fallback, and are signed out without it (`--leaked`). |
| `GENOS_EDGE_SECRET` (MIP-3088) | The value Cloudflare adds to requests it forwards to the API ([`CLOUDFLARE_EDGE_RUNBOOK.md`](CLOUDFLARE_EDGE_RUNBOOK.md) §10). Takes a comma-separated list while it changes. `GENOS_EDGE_ENFORCE` is its switch, not a secret. Set on `backend-django` since 2026-12-14 | Ken | 2026-12-14 (created) | Every API request, if the Cloudflare rule and the variable disagree while `GENOS_EDGE_ENFORCE` is on: keep both values in the variable during the change |
| `FIELD_ENCRYPTION_KEYS` (old name: `OAUTH_TOKEN_ENCRYPTION_KEY`, read when the new one is unset) | Fernet keyring, newest first: stored OAuth tokens, outbound webhook signing secrets, GitHub hook secrets, Web Push subscription keys, and PII (MIP-619: user email, location and bio; the connected-account, team, invite and suppressed-address emails). On **every** genos-api service, crons included: no user row can be read without it (RAILWAY_DEPLOY §3.2) | Ken | 2026-11-29 (`rotate`) | Nothing, done in order (MIP-618, MIP-2687; the `rotate` CLI does it): add the new key **second** on every genos-api service and redeploy, so all can read it; then put it **first** everywhere and redeploy; run `python manage.py rotate_field_keys` on backend-django; then drop the old key and redeploy again. Dropping the old key before that run makes everything still under it unreadable. |
| `BLIND_INDEX_KEYS` | HMAC keyring, newest first, for the email blind index (MIP-619): every lookup by email (sign-in, password reset, invites, suppression) and its uniqueness go through a hash under it. Must share no key with `FIELD_ENCRYPTION_KEYS`. On every genos-api service, like that ring | Ken | 2026-11-29 (`rotate`) | Nothing, done in the same order and the same run: new key second everywhere, then **first** everywhere; redeploy each time; run `python manage.py rotate_field_keys`, which rehashes every row; then drop the old key and redeploy. Dropping it before that run makes every account still hashed under it unfindable, so nobody can sign in. |
| `OPENAI_API_KEY` | Removed from production on 2026-11-29: embeddings and LLM calls go through Vertex | Ken | Removed 2026-11-29 | Nothing: no service reads it |
| `GEMINI_API_KEY` | Removed from production on 2026-11-29 (Vertex mode never reads it) | Ken | Removed 2026-11-29 | Nothing: no service reads it |
| `GEMINI_SA_BASE64` | The Vertex service-account JSON (option B), decoded to `GEMINI_SERVICE_ACCOUNT_FILE` at boot. It's a long-lived private key: rotate it by creating a new key on the service account, then deleting the old one | Ken | 2026-11-29 (`rotate`) | Nothing, if the old key is deleted after the deploy |
| `CLAUDE_API_KEY` | Optional alternate LLM provider | Ken | 2026-11-29 (`rotate`) | As above |
| `COHERE_API_KEY` | Reranking | Ken | Not set (2026-11-29) | As above |
| `LIVEKIT_API_KEY` / `LIVEKIT_API_SECRET` | Huddles (MIP-3530): signs the token that lets a member into one call, the api's calls to LiveKit, and verifies LiveKit's webhooks. On `backend-django`; `reminder-tick` reads them as references. **Not set yet:** huddles are off. These two and `LIVEKIT_URL` (the address, not a secret) must all be set when `HUDDLES_ENABLED` is on, or the api does not start | Operator | n/a (not set: huddles are off) | Make a second key in LiveKit, set both variables, point LiveKit's webhook signing at the new key, redeploy `backend-django`, then delete the old key. Events signed with the other key are refused until both sides match |
| `TAVILY_API_KEY` | Agent web search | Ken | 2026-11-29 (`rotate`) | As above |
| `GIPHY_API_KEY` | GIF picker | Ken | 2026-11-29 (`rotate`) | As above |
| `RESEND_API_KEY` | Outbound email, including the alerts `ops-alert-tick` sends Ken (MIP-772). Set it there too | Ken | 2026-11-29 (`rotate`) | As above. While `ops-alert-tick` has a revoked key, alerts wait unsent and the `uptime` workflow fails with `unsent for over 15 minutes` |
| `ANYMAIL_RESEND_SIGNING_SECRET` | Verifies Resend's bounce/complaint webhooks | Ken | 2026-11-29 (`rotate`) | Webhooks until the Resend endpoint and the variable match again |
| `TURNSTILE_SECRET_KEY` | The human check on the password forms (MIP-2294). Set on `backend-django` since 2026-11-29 (CLOUDFLARE_EDGE_RUNBOOK §9) | Ken | 2026-11-29 (created) | Nothing if rotated in the Cloudflare dashboard with its grace period. After a change, check the log for `turnstile.misconfigured` |
| `STRIPE_SECRET_KEY` | Billing API | Ken | 2026-11-29 (`rotate`) | Nothing, if rolled in the Stripe dashboard with an overlap |
| `STRIPE_WEBHOOK_SECRET` | Verifies Stripe webhooks | Ken | 2026-11-29 (`rotate`) | Webhooks until the endpoint's secret and the variable match again |
| `GITHUB_OAUTH_CLIENT_ID` / `GITHUB_OAUTH_CLIENT_SECRET` | "Connect GitHub" | Ken | 2026-11-29 (`rotate`) | In-flight connects. Stored tokens keep working. |
| `GITHUB_APP_PRIVATE_KEY` | The GitHub App (MIP-2057): mints installation tokens (repository access, read only). With `GITHUB_APP_ID`, `GITHUB_APP_CLIENT_ID` and `GITHUB_APP_SLUG` (not secrets) and the two rows below, required at boot **only** while `GITHUB_APP_ENABLED` is on, on every service that boots the api | Ken | 2026-12-24 (`rotate`) | Nothing, with the overlap GitHub allows (two keys at once). [`GITHUB_APP_MIGRATION_RUNBOOK.md`](GITHUB_APP_MIGRATION_RUNBOOK.md) §7 |
| `GITHUB_APP_CLIENT_SECRET` | The GitHub App's "connect" | Ken | 2026-11-29 (`rotate`) | In-flight connects |
| `GITHUB_APP_WEBHOOK_SECRET` | Verifies the GitHub App's webhooks | Ken | 2026-11-29 (`rotate`) | App deliveries for about a minute, until both sides match; redeliver them from the App's Advanced page |
| `GOOGLE_OAUTH_CLIENT_ID` / `GOOGLE_OAUTH_CLIENT_SECRET` | Google sign-in and calendar connect | Ken | 2026-11-29 (`rotate`) | In-flight sign-ins |
| `WEBPUSH_VAPID_PRIVATE_KEY` / `WEBPUSH_VAPID_PUBLIC_KEY` | Web Push. The frontend's `VITE_VAPID_PUBLIC_KEY` must be the same pair | Ken | 2026-11-29 (`rotate`) | **Every push subscription.** Browsers must resubscribe, and the frontend has to be rebuilt with the new public key. |
| `APNS_PRIVATE_KEY` | Push to the iPhone app (MIP-3487): the `.p8` key from the Apple developer account that signs what the api sends to Apple. With `APNS_KEY_ID` and `APNS_TEAM_ID` (not secrets) on `backend-django`; `reminder-tick` and `schedule-tick` read all three as references. **Not set yet:** no push to iPhones until then | Ken | n/a (not set yet) | Nothing: make a second key, set it with its key id, redeploy the three services, then revoke the old one |
| `APPLE_SIGNIN_KEY` | Sign in with Apple in the phone app (MIP-3489) and on the web (MIP-3967): the `.p8` key from the Apple developer account that answers Apple when a person signs in or deletes their account. With `APPLE_SIGNIN_KEY_ID` (not a secret) and the team's `APNS_TEAM_ID`, on `backend-django`; `schedule-tick` reads all three as references, to end the grants of deleted accounts. The switches are `APPLE_APP_SIGNIN_ENABLED` (the app) and `APPLE_WEB_SIGNIN_ENABLED` (the web, which also needs the Services ID `dev.genosai.web` at Apple). **Not set yet:** there is no Apple button until then | Ken | n/a (not set yet) | Nothing: make a second key, set it with its key id, redeploy `backend-django` and `schedule-tick`, then revoke the old one |

**Keys at the vendors, confirmed 2026-12-13 (Ken):** only the current keys are
active at Anthropic, Tavily, Giphy, Stripe, Resend and OpenAI. There is one
Google Cloud project, and its only service-account key is the one behind
`GEMINI_SA_BASE64` (created 2026-11-29).

## OpenSearch (the `opensearch` service and its clients)

Set on the `opensearch` service. The genos-api services read them as
reference variables (`${{opensearch.…}}`, RAILWAY_DEPLOY §4.4), so each one
is set in one place only. Made by `genos-platform/docker/opensearch/make-certs.sh`
(the TLS three) or `openssl rand` (the password).

| Name | Protects | Owner | Last rotated | A rotation breaks |
| --- | --- | --- | --- | --- |
| `OPENSEARCH_APP_PASSWORD` (clients: `OPENSEARCH_PASSWORD`) | The `genos_app` login: read and write on every tenant's search index | Ken | 2026-11-29 (`rotate`) | Search and indexing until every client has redeployed. The node loads the new password at boot, so redeploy `opensearch` first, then the clients. |
| `OPENSEARCH_TLS_KEY` / `OPENSEARCH_TLS_CERT` | The node's TLS identity, HTTP and transport. **The certificate expires**: record the date `make-certs.sh` prints below, and renew before it | Ken | 2026-11-29 (`rotate`) | Rotated with `OPENSEARCH_TLS_CA`, always: see that row. |
| `OPENSEARCH_TLS_CA` (clients: `OPENSEARCH_CA_CERT`) | The only CA the clients trust for OpenSearch. `make-certs.sh` discards the CA's private key, so every renewal is a new CA and a new node pair together | Ken | 2026-11-29 (`rotate`) | Search on every client until it redeploys with the new CA. Set all three on `opensearch`, redeploy it, then redeploy the clients straight after. |

**Certificate expiry: 2031-12-06**, for both the CA and the node certificate
(re-issued 2026-12-07, MIP-3026; read on the live certificates). Record the new
date here after each `make-certs.sh` run.
Since MIP-772, `ops-alert-tick` mails Ken 30 days before either the CA or
the node certificate expires ([`ALERTS.md`](ALERTS.md), *Certificate
expiring*).

## genos-sockets (backend-flask)

No secret of its own: `SOCKETS_INTERNAL_SECRET` is under "Shared".
genos-sockets reads no JWT key (MIP-621). The state of left-over variables and
vendor-side keys is tracked in Genos.

## genos-collab (backend-collab)

`JWT_SECRET`, `COLLAB_INTERNAL_SECRET` and `PG_PASSWORD`: see "Shared".

## genos-frontend (built into the bundle)

`VITE_*` values are compiled into JavaScript that every visitor downloads.
They are public by construction, so a secret must never be given a `VITE_`
name.

| Name | Notes |
| --- | --- |
| `VITE_POSTHOG_KEY` | PostHog project key. Public by design: it can only send events. |
| `VITE_TURNSTILE_SITE_KEY` | Turnstile site key. Public by design. Set on `frontend` since 2026-11-29 (MIP-2294) |
| `VITE_VAPID_PUBLIC_KEY` | Public half of the VAPID pair above |
| `VITE_LIVEKIT_URL` | The LiveKit address the web app may connect to (huddles). Public. Set on `frontend` at switch-on |

## Outside Railway

| What | Where | Owner | Last rotated | Notes |
| --- | --- | --- | --- | --- |
| Genos API keys (`gnos_…`) and the agents' MCP key: `GENOS_API_KEYS` | Created per user in Settings and stored as SHA-256 hashes | Each key's owner | 2026-11-29 (`rotate`) | Revoke unused ones in Settings. A key used by an agent is stored on that machine; keep it in the OS keychain, not in a script. |
| WarpStream account and agent keys (`aks_…`): `WARPSTREAM_KEYS` | WarpStream console | Ken | 2026-11-29 (`rotate`) | Used only by the 2025 experiments in `genos-platform/infra/deployments`. The old keys were revoked 2026-11-29. |
| genos-frontend Actions secret `OPS_HEALTH_TOKEN` | genos-frontend → Settings → Secrets and variables → Actions | Ken | 2026-11-29 (`rotate`) | Same value as backend-django's (see "Shared"). The `uptime` workflow is its only reader, and the probe never prints it, since the repo's Actions logs are public. |
| Cloudflare Worker `genos-uptime-dispatch` secret `GH_DISPATCH_TOKEN` | Cloudflare → Workers & Pages → the Worker → Settings | Ken | 2026-12-06 (created) | **Scope:** fine-grained PAT, resource owner genos-tech, repository `genos-frontend` only, Actions read and write. Starts the `uptime` workflow ([ALERTS.md](ALERTS.md), "Uptime"). Rotate: `tools/rotate/rotate run GH_DISPATCH_TOKEN` in genos-platform (`tools/uptime-dispatch/README.md`, "New token"). Created 2026-12-06, valid 366 days: expires about 2027-12-07 (confirm on GitHub's token page). |
| genos-docs environment secret `PLUGIN_REPO_TOKEN` (environment `plugin-publish`, which only `main` may use) | genos-docs → Settings → Environments → plugin-publish | Ken | 2026-12-25 (new key) | **Scope:** fine-grained PAT, resource owner genos-tech, repository `genos-claude-plugin` only; Contents read+write and Workflows read+write, nothing else. **Expiry:** 90 days at most (MIP-2270). Pushes `plugins/**` to the public plugin repo that customers install. The gate is the workflow: only the `publish` job of `publish-plugin.yml` reads the secret, and that job runs only on a manual run (`workflow_dispatch`) of `main` by the owner (`github.actor` guard), after the owner read the diff the `preview` job wrote to the run summary; a push never publishes. Rotate by pressing **Regenerate token** on the PAT (the old value stops at once) and updating the environment secret. Created: 2026-11-24; expires: 2027-02-22 (renew before then). |
| genos-platform environment secret `RAILWAY_PLAN_TOKEN` (environment `railway-plan`, which only `main` may use) | genos-platform → Settings → Environments → railway-plan | Ken | 2026-12-25 | Railway project token `github-plan-main`, production. Railway has no read-only token, so it can change production. Only `railway-plan.yml` reads it (the daily drift check). Rotate: a new project token, the environment secret, then delete the old token on Railway (`tools/railway-plan-guard/README.md`). |
| genos-platform repository secrets `STRIPE_PLAN_KEY_TEST`, `STRIPE_PLAN_KEY_LIVE` | genos-platform → Settings → Secrets and variables → Actions | Ken | 2026-12-23 (created) | Restricted Stripe keys, read only. Only `stripe-plan.yml` reads them (the daily drift check). genos-platform's `tools/workflow-secrets` check fails when a workflow uses a secret that is not on its list. |
| GitHub organisation genos-tech | GitHub | Ken | n/a | Secret scanning: each repo runs the blocking `secret-scan` workflow (gitleaks). On genos-frontend, which is public, also turn on GitHub secret scanning and push protection. |
| Railway logins and tokens of each machine: `RAILWAY_CLI_LOGIN` | Railway → Account → Tokens, Sessions | Ken | 2026-11-29 (`rotate`) | They can read every variable. CI uses one project token only: `RAILWAY_PLAN_TOKEN` (above) |

## Removed secrets

| Name | What it was | Removed |
| --- | --- | --- |
| `FLASK_SECRET_KEY` | Signed nothing: genos-sockets issues no session cookie since [genos-sockets #34](https://github.com/genos-tech/genos-sockets/pull/34) (MIP-856). It was on `backend-flask` | 2026-12-13 |
| `BETTERSTACK_SOURCE_TOKEN` | Wrote log lines into the Better Stack source (backend-django only, with `BETTERSTACK_INGEST_URL`) | 2026-12-11: the token went with its source, and it was never left set on a service ([`LOG_ARCHIVE_AND_STATUS_PAGE.md`](LOG_ARCHIVE_AND_STATUS_PAGE.md)) |

## When a secret leaks

0. For a whole sweep, or one of our own keys, use [`SECRET_ROTATION.md`](SECRET_ROTATION.md) with
   `--leaked`.
1. **Revoke it at the issuer first** (the provider console, or a new random
   value on Railway). Deleting it from a file or rewriting git history doesn't
   unpublish it: forks, clones, CI logs and caches already have it.
2. Set the new value on every service in its row, then redeploy them together.
3. Update **Last rotated** here.
4. If it was committed, add its gitleaks fingerprint to that repo's
   `.gitleaksignore` only **after** step 1, with a comment saying it was revoked.
