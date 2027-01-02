# Asset inventory

Every service, domain, data store, repo and third-party account behind Genos:
who owns it, what data it holds, and whether the login has MFA. Written for
MIP-729 on 2026-11-01.

**Owner** is Ken for everything. The team is effectively one operator
([`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §1), so "owner" means "the
person who can log in and fix it", not a separation of duties.

**MFA** status per console is kept in Genos (MIP-771, MIP-2645), not in this
file. Names only, never values: no secret appears here.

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
| `backend-collab` | `genos-collab`: Hocuspocus/Yjs note and task-body editing | Writes `yjs_documents` in Postgres, with a login of its own. Holds `JWT_SECRET`, `COLLAB_INTERNAL_SECRET`, `PG_PASSWORD` | Yes: `backend-collab-production.up.railway.app` (no custom domain) |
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

`retention-purge` is defined in `railway.ts` (MIP-2251). The `railway-*.toml`
files are gone (MIP-2714): every cron is cut over off its config file and lives
in `railway.ts`. The `.railway/README.md` in genos-api is current.

### 1.3 Volumes

| Volume | On | Holds | Backups |
| --- | --- | --- | --- |
| `backend-django-volume` | `backend-django`, at `DJANGO_MEDIA_ROOT` | Every user upload: avatars, attachments, inline images, custom emoji | Daily and weekly (confirmed 2026-12-06, `BACKUP_RESTORE.md` §6) |
| `postgres-volume` | `Postgres` | The database files | Daily and weekly (MIP-1976, `BACKUP_RESTORE.md` §6) |
| (opensearch) | none attached | Nothing: the index is rebuildable (`opensearch_reindex`) | n/a |

---

## 2. Domains and hosts

| Host | Serves | DNS | Proxy | Registrant |
| --- | --- | --- | --- | --- |
| `genosai.dev` | `frontend` | Cloudflare DNS. Record `A 69.46.46.71` when last recorded (2026-08-13) | Cloudflare, on since 2026-12-11 | Cloudflare Registrar, registered 2026-05-20, **expires 2027-05-20** ([`ALERTS.md`](ALERTS.md)) |
| `api.genosai.dev` | `backend-django` | CNAME to a Railway name | Cloudflare, on since 2026-12-11 | same |
| `app.genosai.dev` | `backend-flask` (the sockets host, **not** the web client) | CNAME to a Railway name | Cloudflare, on since 2026-12-25 | same |
| `www.genosai.dev` | A 301 redirect to `genosai.dev` that keeps the path (checked 2026-12-14). No app service behind it | Cloudflare DNS, proxied CNAME | Cloudflare, on since 2026-12-13 | same |
| `backend-collab-production.up.railway.app` | `backend-collab` | Railway's own domain | n/a | Railway |
| Email sending domain (`DEFAULT_FROM_EMAIL`) | Resend sender | SPF on `send.genosai.dev`, DKIM `resend._domainkey` and a DMARC record ([`EMAIL_DOMAIN_SETUP.md`](EMAIL_DOMAIN_SETUP.md)). Added and checked by DNS lookup 2026-12-11 (MIP-2686). Remaining DNS policy items: tracked in Genos | n/a | same |

Registrar lock: on (the registry shows `client transfer prohibited`, recorded
2026-12-13, MIP-3100). Registrar account protection: status kept in Genos.
The closeout §1.1 lists "the `genosai.dev` registrar" as its own row;
`ALERTS.md` says the registrar is Cloudflare.

---

## 3. Data stores

| Store | Owner | Holds | Sensitivity | Encryption | Reachable from internet? |
| --- | --- | --- | --- | --- | --- |
| Postgres `origin` | Ken | Users, teams, chats, tasks, notes, billing state, API keys (SHA-256 hashes), OAuth tokens (Fernet), audit log, every collaborative document (`yjs_documents`), AI usage ledger | **High**. PII columns are Fernet-encrypted (MIP-619) | In transit: TLS 1.2+. At rest: PII columns are app-encrypted; Railway states AES-256 at rest for volumes and backups (docs.railway.com/enterprise/security, read 2026-11-24). Audit report: open item, tracked in Genos (MIP-2284) | No (proxy deleted) |
| Redis | Ken | Caches, throttle counters, presence | Medium (cached responses) | TLS to public hosts only; private network otherwise. At rest: it runs on a Railway volume (`redis-volume`, listed 2026-12-11), and Railway states AES-256 at rest for volumes (docs.railway.com/enterprise/security, read 2026-11-24, not audited) | No (proxy deleted) |
| OpenSearch | Ken | Search index of tenant content | **High** (tenant content) | TLS on HTTP and transport; auth required (MIP-721). Certificates expire: see `ALERTS.md`, *Certificate expiring* | No |
| Media volume | Ken | User uploads | **High** | Railway states AES-256 at rest (2026-11-24, see Postgres row) | Through the api only, per-file ACL |
| Railway logs | Ken | Request and error lines, redacted (MIP-622) | Medium | Railway's | Project members |
| Google Cloud Storage buckets | Ken | The `ai-cost-reports` bucket (cost dashboards, totals only since MIP-1791: no user ids; pages written before that carried per-user spend and are purged by a lifecycle rule; 400-day retention); a leftover `<project>-media` bucket from the destroyed stack that [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §8.1 says to delete | Low to Medium | Google's | Per bucket IAM. Open item, tracked in Genos. |
| Off-Railway backup | Ken | Open item, tracked in Genos (MIP-773). | n/a | n/a | n/a |
| Operator laptop | Ken | Genos MCP key, shell history, Railway and GitHub CLI logins | Medium to High | Open item, tracked in Genos. | n/a |

---

## 4. Repositories (`github.com/genos-tech`)

| Repo | Visibility (2026-12-25) | Holds | Owner |
| --- | --- | --- | --- |
| `genos-api` | **Public** | Django backend, `.railway/railway.ts`. No secrets (blocking `gitleaks` scan, MIP-720) | Ken |
| `genos-frontend` | **Public** | Web client; the `uptime` workflow and its **public Actions logs**; Actions secret `OPS_HEALTH_TOKEN` | Ken |
| `genos-sockets` | Private | Socket.IO backend | Ken |
| `genos-collab` | Private | Hocuspocus server | Ken |
| `genos-platform` | **Public** | docker-compose, Terraform (GCP, paused), OpenSearch Dockerfile. Old WarpStream and agent keys in its git history were revoked 2026-11-29 (MIP-733) | Ken |
| `genos-docs` | **Public** | This documentation | Ken |
| `genos-mobile` | **Public** | Phone app (React Native, Expo) | Ken |
| `genos-desktop` | **Public** | Desktop app (Electron) | Ken |
| `genos-claude-plugin` | **Public** | The published Claude plugin; written by the publish job of genos-docs | Ken |

Per-repo hardening state (secret scanning, push protection, Dependabot,
CodeQL) is console settings; open items are tracked in Genos.
Dependabot alerts and security updates were read as on for all six repos on
2026-11-29 ([`DEPENDENCY_UPDATES.md`](DEPENDENCY_UPDATES.md)). Organisation
sign-in requirements: tracked in Genos.

**Branch rulesets (read from the GitHub API on 2026-12-25).** The organisation
is on the GitHub Team plan, so private repos can have rulesets too. The eight
repos below each have one ruleset, `genos-branch-rule`, **enforcement `active`**
on the default branch (the older notes that call it `evaluate` mode, MIP-898,
are out of date). It forbids deleting the branch and force-pushing, requires a
pull request and requires these status checks to pass:

| Repo | Required checks |
| --- | --- |
| `genos-api` | `backend-django (required-first)`, `pip-audit (required)`, `gitleaks (required)`, `migration-leaf`, `CodeQL` |
| `genos-frontend` | `frontend-test (required-first)`, `npm audit (required)`, `gitleaks (required)`, `frontend-build (required)`, `CodeQL` |
| `genos-sockets` | `backend-flask (required-first)`, `pip-audit (required)`, `bandit (required)`, `gitleaks (required)` |
| `genos-collab` | `collab (smoke)`, `gitleaks (required)` |
| `genos-mobile` | `format, lint, types, tests`, `gitleaks`, `CodeQL` |
| `genos-desktop` | `test`, `gitleaks`, `CodeQL` |
| `genos-platform`, `genos-docs` | `gitleaks (required)` |

`genos-claude-plugin` forbids deleting the branch and force-pushing; the publish
job writes to it. A required check is matched by its job name: renaming a job
needs the same change in the ruleset. The CI-side details of the evals are in
[`MCP_SERVER.md` §6.2](MCP_SERVER.md) and
[`../spotlight/SPOTLIGHT_EVALS_CI.md`](../spotlight/SPOTLIGHT_EVALS_CI.md).

---

## 5. Third-party accounts

Everything below is a login that can read, spend or change something. For
what each receives from Genos see [`THIRD_PARTY_REVIEW.md`](THIRD_PARTY_REVIEW.md).
**MFA status per account is kept in Genos** (MIP-771, MIP-2645). The secret
names are in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).

| Account | Used for | Owner | Holds / can reach | Secret(s) it issues | MFA |
| --- | --- | --- | --- | --- | --- |
| The email account behind all of these | Password resets for every console below | Ken | Takeover of all other accounts | none | In Genos |
| Railway | Hosting; the whole production project | Ken | **Every variable (every member reads all), logs, deploys, volumes** | CLI and API tokens (Railway says it revoked all of them after the incident) | In Genos |
| GitHub org `genos-tech` | Source, CI (Actions), PRs | Ken | All six repos; Actions logs and secrets; GitHub audit log | GitHub OAuth App client (see below) | In Genos |
| GitHub OAuth App | "Connect GitHub" for users. Asks the `repo` scope when connecting, read-only is enforced by the app (`origin/services/oauth/github.py`) | Ken | Users' stored GitHub tokens (encrypted) can act on their private repos | `GITHUB_OAUTH_CLIENT_ID/SECRET` | In Genos |
| Cloudflare | DNS for `genosai.dev`; proxy and edge rules for the apex and api (since 2026-12-11) and the chat host (since 2026-12-25); CAA records (since 2027-01-02); Turnstile; registrar | Ken | DNS (a hijack redirects every host); all web, api and chat traffic through the proxy; registration | none | In Genos |
| Stripe | Billing: customers, subscriptions, invoices | Ken | Customer emails and names, plan and payment state (no card numbers on Genos) | `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` | In Genos |
| Resend | Outbound email (sign-up, reset, notifications, ops alerts) | Ken | Sent-mail log with recipients and message excerpts; the sending domain | `RESEND_API_KEY`, `ANYMAIL_RESEND_SIGNING_SECRET` | In Genos |
| OpenAI | Embeddings (code default) and optional LLM | Ken | Usage log; whatever content its retention keeps | `OPENAI_API_KEY` | In Genos |
| Google: AI Studio / Vertex, GCP project, OAuth clients | Gemini LLM (code default), optional Vertex embeddings; Google sign-in and Calendar | Ken | Usage; the Vertex service account; users' Calendar tokens (encrypted in Genos) | `GEMINI_API_KEY`, `GEMINI_SA_BASE64`, `GOOGLE_OAUTH_CLIENT_ID/SECRET` | In Genos |
| Anthropic | Optional alternate LLM | Ken | Usage | `CLAUDE_API_KEY` | In Genos |
| Cohere | Optional reranker (used only if `RAG_RERANKER_PROVIDER=cohere`) | Ken | Query and snippets if selected | `COHERE_API_KEY` | In Genos |
| Tavily | Agent web search | Ken | Search queries | `TAVILY_API_KEY` | In Genos |
| GIPHY | GIF picker | Ken | Search terms typed in the picker | `GIPHY_API_KEY` | In Genos |
| PostHog (US cloud, production host read 2026-11-29) | Product analytics | Ken | Event stream with user id, team id, team name, role | `VITE_POSTHOG_KEY` (public by design) | In Genos |
| WarpStream | 2025 experiments only | Ken | Nothing in use; old keys revoked 2026-11-29 | `aks_…` keys | In Genos |
| Browser push services (Apple, Google, Mozilla) | Delivery of Web Push | none (no account) | Push payloads and endpoint URLs | `WEBPUSH_VAPID_*` (ours) | n/a |
| Svix (through Resend) | Signs Resend's webhooks | none (no account) | Bounce and complaint events | `ANYMAIL_RESEND_SIGNING_SECRET` | n/a |
| Genos API keys (`gnos_…`) | Machine access to one user's data (public API and MCP) | Each key's user | Whatever the owner can see, in the key's team | The keys themselves, SHA-256 hashed in Postgres | n/a (revocable by the owner and, for team keys, the team owner) |

---

## 6. Keeping this current

- When a service, host, vendor or repo is added or removed, change this file
  in the same PR. The recurring review in MIP-775 is where it is re-read.
- Per-account sign-in protection and member counts for Railway, GitHub,
  Cloudflare and Stripe are recorded in Genos, not here.
- Do not paste a recovery code, key or password here, or in the PR.
