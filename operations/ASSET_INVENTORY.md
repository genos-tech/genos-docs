# Asset inventory

Every service, domain, data store, repo and third-party account behind Genos:
who owns it, what data it holds, and whether the login has MFA. Written for
MIP-729 on 2026-11-01.

**Owner** is Ken for everything. The team is effectively one operator
([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §1), so "owner" means "the
person who can log in and fix it", not a separation of duties.

**MFA** is `TBD (operator)` on every console. Nothing in the repos can
know it. **MIP-771** fills the column: its acceptance criteria ask for the MFA
type, the member list and the date per account, recorded here. (Genos shows
MIP-771 as Closed, but the per-account result is not on the task, so fill it
in from the source of truth, the console itself.) Names only, never values:
no secret appears in this file.

Secrets are listed by name in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md);
this file does not repeat them.

Sources: [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) (topology),
`genos-api/.railway/railway.ts` (the 14 cron services since MIP-857),
[`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md),
[`BACKUP_RESTORE.md`](BACKUP_RESTORE.md),
[`EDGE_TLS_POLICY.md`](EDGE_TLS_POLICY.md), `gh repo list genos-tech`
(2026-11-01). No `railway` command was run to write this, so the live
project may differ: **re-check against `railway status`** and fix this file
if it does.

---

## 1. Services (one Railway project)

Production runs only on Railway. 21 services.

### 1.1 Web and data services

| Service | Role | Holds | Public? |
| --- | --- | --- | --- |
| `frontend` | The web client (`serve -s dist`), built from `genos-frontend` | Nothing at rest. `VITE_*` values are baked into the public bundle | Yes: `genosai.dev` |
| `backend-django` | `genos-api`: REST, auth, chat/task/note/project data, billing, the AI agent, the public API and MCP, media serving | Holds the **most secrets** (`SECRETS_INVENTORY.md` genos-api table) and the media volume. Reads and writes all tenant data | Yes: `api.genosai.dev` |
| `backend-flask` | `genos-sockets`: Socket.IO chat delivery, mentions, reactions, presence | No data store. `FLASK_SECRET_KEY` and `CORS_ORIGINS`; forwards each user's token to the api | Yes: `app.genosai.dev` |
| `backend-collab` | `genos-collab`: Hocuspocus/Yjs note and task-body editing | Writes `yjs_documents` in Postgres. Holds `JWT_SECRET`, `COLLAB_INTERNAL_SECRET`, `PG_PASSWORD` | Yes: `backend-collab-production.up.railway.app` (no custom domain) |
| `opensearch` | Search index and agent retrieval store (built from `genos-platform/docker/opensearch/Dockerfile`) | **Plaintext copy of searchable tenant content** (chats, tasks, notes), the `genos_app` login, TLS key | No: private network only, the node refuses to boot with a public domain |
| `Postgres` | Railway plugin. Primary database `origin`, plus the `postgres-volume` (500 MB, about 40% full on 2026-11-01) | Everything durable; PII columns Fernet-encrypted. See §3 | No: TCP proxy **deleted** 2026-11-01 |
| `Redis` | Railway plugin. Caches, throttle counters, presence | Short-lived copies of API responses (up to 1 h), counters | No: TCP proxy **deleted** 2026-11-01 |

### 1.2 Cron services (genos-api image, defined in `.railway/railway.ts`)

Each holds a copy of the api's variables (every genos-api service needs
`FIELD_ENCRYPTION_KEYS` and `BLIND_INDEX_KEYS`, `RAILWAY_DEPLOY.md` §3.2) and
reads tenant data. Their schedules are the `cronSchedule` in `railway.ts`.

| Service | Schedule | What it does | Sends data out? |
| --- | --- | --- | --- |
| `ops-alert-tick` | every 5 min | Mails the alert queue to `OPS_ALERT_EMAIL` | Resend |
| `security-event-prune` | daily 03:30 | Deletes `SecurityEvent` rows past retention | No |
| `webhook-deliver` | every 5 min (drains 4 min) | Delivers tenants' outbound webhooks | **Tenants' URLs** |
| `email-notify` | every 5 min | Batched notification emails (message excerpts) | Resend |
| `agent-digest` | hourly, at 08:00 local | Proactive digest: runs a real agent turn | LLM provider, Web Push, Resend |
| `reminder-tick` | every 5 min (drains 4 min) | Message and to-do reminders | Web Push |
| `opensearch-reindexer` | every 10 min | Re-embeds and indexes changed content | **Embedding provider**, OpenSearch |
| `opensearch-maintenance` | daily 05:00 | Reclaims deleted documents | No |
| `agent-judge-sampler` | hourly | Samples agent answers for an LLM judge | LLM provider |
| `ai-cost-dashboard-daily` / `-weekly` / `-monthly` | 06:15 daily / 06:30 Mon / 06:45 on the 1st | Builds AI cost dashboards, uploads to a `gs://` bucket | Google Cloud Storage (`ENVIRONMENTS.md`) |
| `demo-user-cleanup` | daily 03:00 | Deletes expired demo users | No |

Declared in the repo but **not** in `railway.ts`: `railway-retention-purge.toml`
(`retention_purge`, MIP-728). Whether a `retention-purge` service exists on
Railway is `TBD (operator)`; the closeout (§8) treats it as not yet created.

`RAILWAY_DEPLOY.md` still lists the crons under `railway-*.toml` Config Paths
and says "22 services" over 22 rows (MIP-861 added `reconcile-pr-deliveries`,
defined in `railway.ts` only). The Config Path column is stale since MIP-857; the
`.railway/README.md` in genos-api is current.

### 1.3 Volumes

| Volume | On | Holds | Backups |
| --- | --- | --- | --- |
| `backend-django-volume` | `backend-django`, at `DJANGO_MEDIA_ROOT` | Every user upload: avatars, attachments, inline images, custom emoji | `TBD (operator)` (MIP-756, `BACKUP_RESTORE.md` §6) |
| `postgres-volume` | `Postgres` | The database files | `TBD (operator)` (MIP-756) |
| (opensearch) | none attached | Nothing: the index is rebuildable (`opensearch_reindex`) | n/a |

---

## 2. Domains and hosts

| Host | Serves | DNS | Proxy | Registrant |
| --- | --- | --- | --- | --- |
| `genosai.dev` | `frontend` | Cloudflare DNS. Record `A 69.46.46.71` when last recorded (2026-08-13) | Not proxied (no `cf-ray`, 2026-11-01) | Cloudflare Registrar, registered 2026-05-20, **expires 2027-05-20** ([`ALERTS.md`](ALERTS.md)) |
| `api.genosai.dev` | `backend-django` | CNAME to a Railway name | Not proxied | same |
| `app.genosai.dev` | `backend-flask` (the sockets host, **not** the web client) | CNAME to a Railway name | Not proxied | same |
| `www.genosai.dev` | Nothing the app knows about | `TBD (operator)` | `TBD` | same |
| `backend-collab-production.up.railway.app` | `backend-collab` | Railway's own domain | n/a | Railway |
| Email sending domain (`DEFAULT_FROM_EMAIL`) | Resend sender | `TBD (operator)`: the SPF/DKIM/DMARC records per [`EMAIL_DOMAIN_SETUP.md`](EMAIL_DOMAIN_SETUP.md) | n/a | `TBD` |
| `gcp.*` records | A GCP environment that does not exist | Stale; delete when convenient | n/a | n/a |

Registrar lock and registrar MFA: `TBD (operator)`. The closeout §1.1 lists
"the `genosai.dev` registrar" as its own row; `ALERTS.md` says the registrar
is Cloudflare. Confirm whether that is one login or two.

---

## 3. Data stores

| Store | Owner | Holds | Sensitivity | Encryption | Reachable from internet? |
| --- | --- | --- | --- | --- | --- |
| Postgres `origin` | Ken | Users, teams, chats, tasks, notes, billing state, API keys (SHA-256 hashes), OAuth tokens (Fernet), audit log, every collaborative document (`yjs_documents`), AI usage ledger | **High**. Content is plaintext; PII columns are Fernet-encrypted (MIP-619) | In transit: TLS 1.2+. At rest: app-level for PII only; Railway states AES-256 at rest for volumes and backups (docs.railway.com/enterprise/security, read 2026-11-24; not audited, SOC 2 report requested: `RAILWAY_ATTESTATION_REQUEST.md`) | No (proxy deleted) |
| Redis | Ken | Caches, throttle counters, presence | Medium (cached responses) | TLS to public hosts only; private network otherwise. At rest `TBD` | No (proxy deleted) |
| OpenSearch | Ken | Search index of tenant content | **High** (plaintext content) | TLS on HTTP and transport; auth required (MIP-721). Certs expire (date `TBD`, see `SECRETS_INVENTORY.md`) | No |
| Media volume | Ken | User uploads | **High** | None at app level; Railway states AES-256 at rest (2026-11-24, see Postgres row) | Through the api only, per-file ACL |
| Railway logs | Ken | Request and error lines, redacted (MIP-622) | Medium | Railway's | Any project member |
| Google Cloud Storage buckets (paused project) | Ken | The `ai-cost-reports` bucket (cost dashboards, totals only since MIP-1791: no user ids; pages written before that carried per-user spend and are purged by a lifecycle rule; 400-day retention); a leftover `<project>-media` bucket from the destroyed stack that [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §8.1 says to delete | Low to Medium | Google's | Per bucket IAM, `TBD` |
| Off-Railway backup | Ken | **Does not exist yet** (MIP-773, Blocked on a location decision) | n/a | n/a | n/a |
| Operator laptop | Ken | `~/.claude.json` holds the Genos MCP key in plaintext; shell history; Railway and GitHub CLI logins | Medium to High | FileVault and screen lock: `TBD (operator)` (MIP-771) | n/a |

---

## 4. Repositories (`github.com/genos-tech`)

| Repo | Visibility (2026-11-01) | Holds | Owner |
| --- | --- | --- | --- |
| `genos-api` | **Public** | Django backend, `.railway/railway.ts`. No secrets (blocking `gitleaks` scan, MIP-720) | Ken |
| `genos-frontend` | **Public** | Web client; the `uptime` workflow and its **public Actions logs**; Actions secret `OPS_HEALTH_TOKEN` | Ken |
| `genos-sockets` | Private | Socket.IO backend | Ken |
| `genos-collab` | Private | Hocuspocus server | Ken |
| `genos-platform` | Private | docker-compose, Terraform (GCP, paused), OpenSearch Dockerfile. Three WarpStream account keys and an agent key are in its **git history** since 2025-07; revocation is MIP-733 (Pending) | Ken |
| `genos-docs` | Private | This documentation | Ken |

Per-repo hardening state (secret scanning, push protection, Dependabot,
CodeQL) is console settings; the open steps are MIP-733 and MIP-753.
Dependabot alerts and security updates were read as on for all six repos on
2026-11-29 ([`DEPENDENCY_UPDATES.md`](DEPENDENCY_UPDATES.md)). GitHub
org `genos-tech` MFA requirement: `TBD (operator)`.

**Branch rulesets (read from the GitHub API on 2026-11-15).** The two public
repos each have one ruleset, `genos-branch-rule`, **enforcement `active`** on the
default branch (the older notes that call it `evaluate` mode, MIP-898, are out
of date). It forbids deleting the branch and force-pushing, requires a pull
request (0 approvals; the one bypass actor is the repository Admin role, "pull
request" mode) and requires these status checks to pass:

| Repo | Required checks |
| --- | --- |
| `genos-api` | `backend-django (required-first)`, `pip-audit (required)`, `gitleaks (required)`, `migration-leaf` |
| `genos-frontend` | `frontend-test (required-first)`, `npm audit (required)`, `gitleaks (required)`, `frontend-build (required)` |

Not required, so they report but never block: `agent-evals (quality gate)` and its
`gate (which files changed)` job, `frontend-quality`, CodeQL. There is no classic
branch protection on genos-api. The private repos (`genos-sockets`, `genos-collab`,
`genos-platform`, `genos-docs`) have no ruleset: the API answers 403 "Upgrade to
GitHub Pro or make this repository public", so a ruleset is not available to them on
the current plan. The CI-side details of the evals are in
[`MCP_SERVER.md` §6.2](MCP_SERVER.md) and
[`../spotlight/SPOTLIGHT_EVALS_CI.md`](../spotlight/SPOTLIGHT_EVALS_CI.md).

---

## 5. Third-party accounts

Everything below is a login that can read, spend or change something. For
what each receives from Genos see [`THIRD_PARTY_REVIEW.md`](THIRD_PARTY_REVIEW.md).
**MFA is `TBD (operator)` for every row**; MIP-771 records it. The secret
names are in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).

| Account | Used for | Owner | Holds / can reach | Secret(s) it issues | MFA |
| --- | --- | --- | --- | --- | --- |
| The email account behind all of these | Password resets for every console below | Ken | Takeover of all other accounts | none | TBD (operator) |
| Railway | Hosting; the whole production project | Ken | **Every variable (every member reads all), logs, deploys, volumes** | CLI and API tokens (Railway says it revoked all of them after the incident) | TBD (operator) |
| GitHub org `genos-tech` | Source, CI (Actions), PRs | Ken | All six repos; Actions logs and secrets; GitHub audit log | GitHub OAuth App client (see below) | TBD (operator) |
| GitHub OAuth App | "Connect GitHub" for users. Asks the `repo` scope when connecting, read-only is enforced by the app (`origin/services/oauth/github.py`) | Ken | Users' stored GitHub tokens (encrypted) can act on their private repos | `GITHUB_OAUTH_CLIENT_ID/SECRET`, `GITHUB_WEBHOOK_SECRET` (legacy) | TBD (operator) |
| Cloudflare | DNS for `genosai.dev`; registrar | Ken | DNS (a hijack redirects every host); registration | none | TBD (operator) |
| Stripe | Billing: customers, subscriptions, invoices | Ken | Customer emails and names, plan and payment state (no card numbers on Genos) | `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` | TBD (operator) |
| Resend | Outbound email (sign-up, reset, notifications, ops alerts) | Ken | Sent-mail log with recipients and message excerpts; the sending domain | `RESEND_API_KEY`, `ANYMAIL_RESEND_SIGNING_SECRET` | TBD (operator) |
| OpenAI | Embeddings (code default) and optional LLM | Ken | Usage log; whatever content its retention keeps | `OPENAI_API_KEY` | TBD (operator) |
| Google: AI Studio / Vertex, GCP project, OAuth clients | Gemini LLM (code default), optional Vertex embeddings; Google sign-in and Calendar | Ken | Usage; the Vertex service account; users' Calendar tokens (encrypted in Genos) | `GEMINI_API_KEY`, `GEMINI_SA_BASE64`, `GOOGLE_OAUTH_CLIENT_ID/SECRET` | TBD (operator) |
| Anthropic | Optional alternate LLM | Ken | Usage | `CLAUDE_API_KEY` | TBD (operator) |
| Cohere | Optional reranker (used only if `RAG_RERANKER_PROVIDER=cohere`) | Ken | Query and snippets if selected | `COHERE_API_KEY` | TBD (operator) |
| Tavily | Agent web search | Ken | Search queries | `TAVILY_API_KEY` | TBD (operator) |
| GIPHY | GIF picker | Ken | Search terms typed in the picker | `GIPHY_API_KEY` | TBD (operator) |
| PostHog (US cloud, production host read 2026-11-29) | Product analytics | Ken | Event stream with user id, team id, team name, role | `VITE_POSTHOG_KEY` (public by design) | TBD (operator) |
| WarpStream | 2025 experiments only | Ken | Nothing in use; keys leaked in git history | `aks_…` keys | TBD (operator); **close the account after MIP-733 revokes the keys** |
| Browser push services (Apple, Google, Mozilla) | Delivery of Web Push | none (no account) | Push payloads and endpoint URLs | `WEBPUSH_VAPID_*` (ours) | n/a |
| Svix (through Resend) | Signs Resend's webhooks | none (no account) | Bounce and complaint events | `ANYMAIL_RESEND_SIGNING_SECRET` | n/a |
| Genos API keys (`gnos_…`) | Machine access to one user's data (public API and MCP) | Each key's user | Whatever the owner can see, in the key's team | The keys themselves, SHA-256 hashed in Postgres | n/a (revocable by the owner and, for team keys, the team owner) |

---

## 6. Keeping this current

- When a service, host, vendor or repo is added or removed, change this file
  in the same PR. The recurring review in MIP-775 is where it is re-read.
- `TBD (operator)` cells are the checklist for MIP-771. Replace each with
  `<MFA type>, <date>` (a passkey, hardware key or TOTP; never "SMS" without
  saying so) and add the member count for Railway, GitHub, Cloudflare and
  Stripe.
- Do not paste a recovery code, key or password here, or in the PR.
