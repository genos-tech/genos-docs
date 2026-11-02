# Third-party review

For each processor Genos sends data to: what it receives (checked in the code
on `main`, 2026-11-01), where its security or DPA page is, and whether Genos
still needs it. Written for MIP-729.

**Rules for this page.**

- *Receives* is what the code passes, with the module. It is not what the
  vendor keeps; vendor retention and training terms are **not recorded in
  this repo** and are `TBD (operator)` for every vendor below.
- A **DPA / security page** is given only where the page was opened on
  2026-11-01 and confirmed to be what it says. Everything else is `TBD`. A
  link that opens is not a signed agreement: whether Genos has **accepted**
  any DPA is `TBD (operator)` for every row.
- Which of the optional providers is **live in production** depends on
  Railway variables (`LLM_PROVIDER`, `EMBEDDING_PROVIDER`,
  `RAG_RERANKER_PROVIDER`, `GEMINI_USE_VERTEX`, `EMAIL_BACKEND`, and the
  presence of each `*_API_KEY`). The code defaults are given. Reading the
  **names** (not values) on `backend-django` settles it: `railway variables
  --service backend-django` prints values, so read it in the dashboard or
  filter to names, and never paste the output.
- "Needed?" is a recommendation for the operator to confirm, not a decision.

Related: [`THREAT_MODEL.md`](THREAT_MODEL.md) §6,
[`ASSET_INVENTORY.md`](ASSET_INVENTORY.md) §5,
[`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).

---

## 1. Summary

| Processor | Receives (short) | Needed? | Flag |
| --- | --- | --- | --- |
| Railway | Everything (hosts it) | Yes | Disclosure 2026-10-21; any member reads all variables |
| LLM: Google Gemini (default) | Questions, retrieved workspace text, tool results | Yes | Vertex vs AI Studio changes which terms apply (`TBD`) |
| Embeddings: OpenAI (default) | **Every indexed chunk** of tenant content, and search queries | Yes, or move to Vertex | Largest content flow. Not named on the privacy page |
| LLM: Anthropic | Same as Gemini, if selected | Optional | `TBD` if used |
| Cohere | Query + snippets, only if selected | **Probably not** | Dead secret if `RAG_RERANKER_PROVIDER` is not `cohere` |
| Tavily | The agent's web-search query | Yes, while the web tool ships | Exfiltration path, guarded by a tripwire |
| Stripe | Account email, name, ids, plan | Yes | MIP-767 decided: the email stays (Stripe requires it). Account deletion does not touch the Stripe customer (§3.6) |
| Resend | Recipient, subject, message excerpts | Yes | Excerpts, not only addresses |
| PostHog | User id, team id, role, page path (the team name is no longer sent, MIP-864) | Questionable | On by default, with an **opt-out** in Settings; no opt-in prompt. Decided: keep default-on |
| GIPHY | Search term; users' browsers fetch the media | Optional feature | Browser contacts GIPHY's CDN directly |
| GitHub | OAuth identity; with "connect": `repo` scope | Yes (feature) | Broad scope, read-only by app logic only |
| Google OAuth and Calendar | Identity; calendar events | Yes (feature) | Read/write scope |
| Web Push services | Encrypted push payloads | Yes (feature) | Payload carries a message excerpt |
| Cloudflare | DNS and registration only | Yes | Not proxying traffic |
| Google Cloud Storage | AI cost dashboards | Probably not | GCP paused; see §3.12 |
| WarpStream | Nothing now | **No** | Close the account after the keys are revoked |
| Customers' webhook URLs | Chat and task payloads, by their choice | By design | Not a vendor |

---

## 2. Hosting

### 2.1 Railway

- **Receives:** everything: all tenant data, all secrets (as variables), logs.
  It is the only production host.
- **Needed:** yes.
- **Flags:**
  - 2026-10-21 disclosure: variables may have been read; rotation is MIP-791
    ([`THREAT_MODEL.md`](THREAT_MODEL.md) §1).
  - Encryption at rest, backup schedule and retention, and log retention are
    dashboard or support facts, `TBD` (MIP-756).
  - Region: the cron services declare `asia-southeast1-eqsg3a`
    (`.railway/railway.ts`). The region of the other services and of Postgres
    is `TBD (operator)`. It matters for the transfer questions in
    [`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §7.
- **DPA:** <https://railway.com/legal/dpa> (opened; titled as a Data
  Processing Addendum). Accepted: `TBD`.

### 2.2 Cloudflare

- **Receives:** DNS records for `genosai.dev`; registrar data. **No traffic**:
  none of the hosts is proxied (checked 2026-11-01).
- **Needed:** yes. **DPA / security page:** `TBD`.

---

## 3. Processors, one by one

### 3.1 LLM provider: Google Gemini (code default `LLM_PROVIDER=gemini`)

- **Receives** (`origin/search_engine/llm/gemini_client.py`, the agent in
  `origin/search_engine/agent/`): the user's question, the system prompt, the
  conversation, and **tool results containing tenant content** (tasks,
  notes, messages, PR data, calendar entries), fenced in
  `<workspace_content>`. The same client serves the note and thread
  summaries, the proactive digest (`agent-digest`, a real agent turn) and the
  answer judge (`agent-judge-sampler`). With the default reranker
  (`RAG_RERANKER_PROVIDER=llm`) titles and snippets of candidate results go
  to the LLM too.
- **Two routes:** AI Studio with `GEMINI_API_KEY`, or Vertex with a service
  account (`GEMINI_USE_VERTEX`, `GEMINI_SA_BASE64`). The docs
  ([`ENVIRONMENTS.md`](ENVIRONMENTS.md)) say production Vertex runs through
  the surviving GCP project's service account. Which route is live is `TBD
  (operator)`. They fall under different terms.
- **Needed:** yes (the agent).
- **Flags:** the public privacy page says AI is "via business-tier APIs …
  that do not train on your data". Nothing in the repos documents the
  agreement behind that claim. Confirm it for the route in use.
- **DPA:** Google Cloud's addendum, confirmed to open:
  <https://cloud.google.com/terms/data-processing-addendum> (titled "Cloud
  Data Processing Addendum (Customers)"). Whether it covers the Gemini API
  (AI Studio) key route is `TBD`. Vertex runs under Google Cloud terms.

### 3.2 Embeddings: OpenAI (code default `EMBEDDING_PROVIDER=openai`)

- **Receives** (`origin/search_engine/embeddings/openai_embedder.py`, called by
  `opensearch-reindexer` and by search): the text of **every chunk Genos
  indexes**, which means chat messages, task text, note text, and each search
  query typed (Spotlight typeahead embeds queries; results are cached under a
  hash of model plus text for 10 minutes by default).
- **Needed:** yes, an embedder is required for search. The alternative is
  already coded: `EMBEDDING_PROVIDER=vertex` keeps it inside Google (one
  fewer processor). Switching needs a reindex.
- **Flags:** this is the largest outbound content flow. **OpenAI is not on
  the public privacy page** (`genos-frontend/src/lp/PrivacyPage.tsx` names
  Gemini and Claude only). Also an optional LLM provider
  (`origin/search_engine/llm/openai_client.py`).
- **DPA:** `TBD`. Two OpenAI URLs tried on 2026-11-01 did not load; find the
  current page in the OpenAI dashboard.

### 3.3 LLM provider: Anthropic (optional, `CLAUDE_API_KEY`)

- **Receives:** the same as §3.1 when selected (`origin/search_engine/llm/claude_client.py`).
- **Needed:** `TBD`. If no model is routed to it, remove `CLAUDE_API_KEY` and
  delete the account. The privacy page names it.
- **DPA:** `TBD` (the address tried returned 404).

### 3.4 Reranker: Cohere (optional)

- **Receives** (`origin/search_engine/reranker.py`): the search query and, per
  candidate, **title plus a truncated snippet**, up to 100 documents per call,
  but only when `RAG_RERANKER_PROVIDER=cohere`. The code default is `llm`
  (§3.1).
- **Needed:** probably not. `COHERE_API_KEY` is listed as a production secret
  in `SECRETS_INVENTORY.md`; if the provider is `llm`, the key is a **dead
  secret**: delete it and the account, one less thing in the Railway
  disclosure's blast radius.
- **Not on the privacy page.** **DPA:** `TBD`.

### 3.5 Tavily (web search)

- **Receives** (`origin/search_engine/agent/tools/web_search.py`): the
  model-written `query` string, `search_depth="advanced"`, result count. It
  **leaves Genos verbatim**, so it is an exfiltration channel if the model is
  steered. Guard: `origin/search_engine/agent/egress.py` refuses a query that
  repeats a long run of retrieved text or an email, URL or long id the user
  did not type. It is a tripwire and cannot see a paraphrase
  ([`THREAT_MODEL.md`](THREAT_MODEL.md) §5).
- **Needed:** yes while the agent offers live web search. The cheapest
  mitigation is `AGENT_DISABLED_TOOLS=search_web`
  ([`ROLLBACK.md`](ROLLBACK.md) §1).
- **DPA / security page:** `TBD` (the address tried returned 404).

### 3.6 Stripe

- **Receives** (`origin/services/stripe_billing.py`):
  - `Customer.create` for a user: `email` (the account email, decrypted at
    call time), `name` (the username), `metadata.genos_user_id`.
  - For a team: `team_email`, `team_name`, `metadata.genos_team_id`.
  - Checkout sessions: price, quantity (team seats), `client_reference_id`
    (user id), `metadata` with plan, success and cancel URLs, Stripe Tax and
    promotion-code flags. Card details are entered on Stripe's hosted page and
    never touch Genos.
  - Inbound: signed webhooks (`STRIPE_WEBHOOK_SECRET`).
- **Needed:** yes.
- **Flags:**
  - **MIP-767 (decided, 2026-11-02): the customer email stays.** Stripe
    requires it for the customer (receipts, Checkout prefill), so dropping it
    is not an option. Stripe is recorded as a processor on the privacy page.
  - **Email changes:** `stripe_billing.py` never calls `Customer.modify`, so a
    changed email would not reach Stripe. As of 2026-11-02 a search of
    `genos-api` found no code that assigns a new email to an existing user, so
    there is nothing to sync today. Any feature that lets a user change their
    email must also update the Stripe customer. (A search is not proof; recheck
    when adding such a feature.)
  - **Account deletion leaves the Stripe customer (decided 2026-11-02: for
    now, nothing is deleted in Stripe).** `services/account_deletion.py`
    anonymizes the Genos row and never mentions Stripe, so the customer's
    email and username remain at Stripe after erasure, with the billing
    history. The privacy page says so (genos-frontend #575). If deletion at
    Stripe is ever added (delete vs. anonymize is a legal question, since
    Stripe may need to keep billing records), that sentence changes with it.
    Tracked as MIP-874, which stays as the record of the decision.
  - The team email goes in as well; for a team that email is also PII.
  - Stripe is exposed to the 2026-10-21 Railway disclosure through the key:
    export logs before rolling it (closeout §1.3).
- **DPA:** <https://stripe.com/legal/dpa> (opened; Stripe's data processing
  agreement). Accepted: `TBD`.

### 3.7 Resend (email)

- **Receives** (`origin/services/email.py`, `email_enqueue.py`,
  `email_notify_send.py`): recipient address, subject, HTML and text body, and
  `List-Unsubscribe` headers. Bodies include **truncated message text**
  (`body_text`) for chat notifications, task and note titles and links, the
  daily digest, sign-up, reset and invite mails, and the operator's own alert
  emails (alert summaries to `OPS_ALERT_EMAIL`). Inbound: bounce and
  complaint webhooks, verified with `ANYMAIL_RESEND_SIGNING_SECRET`
  (`origin/signals/email_suppression_signals.py`).
- **Needed:** yes (verification, reset, alerts).
- **Flags:** content excerpts leave Genos by email, readable by anyone with
  the recipient's mailbox or the Resend log. Per-category opt-outs exist.
  The sending domain and its SPF, DKIM and DMARC records are `TBD (operator)`
  ([`EMAIL_DOMAIN_SETUP.md`](EMAIL_DOMAIN_SETUP.md)).
- **DPA:** <https://resend.com/legal/dpa> (opened; "Data Processing
  Addendum"). Accepted: `TBD`.

### 3.8 PostHog (analytics)

- **Receives** (`genos-frontend/src/services/analytics.ts`,
  `useAnalyticsIdentity.ts`, `useAnalyticsPageviews.ts`, `demoFunnel.ts`):
  - `identify(userId, { teamId, role })`. The user id is stable. The team
    **name** is a customer-chosen name and is **no longer sent** (MIP-864,
    genos-frontend #573; before that it was in the payload). **Already-stored
    `teamName` person properties stay in PostHog until removed in its
    dashboard** (operator).
  - `$pageview` with `path` only (no query string or hash). Whether route
    paths themselves embed ids is `TBD`.
  - Demo-funnel events: `demo_started` (language), `demo_completed` (origin
    of the question, elapsed time, source count), `demo_start_failed`
    (reason).
  - Autocapture and session recording are **off**.
  - Storage: `localStorage+cookie`. The host in the docs' example is
    `https://us.i.posthog.com` ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md));
    the live value is `TBD (operator)`.
- **Needed:** questionable. It measures the demo funnel; nothing in the
  product depends on it. `VITE_POSTHOG_KEY` and `VITE_POSTHOG_HOST` unset
  switch it off entirely (`main.tsx`).
- **Flags:**
  - **On by default**, with an opt-out in Settings, Privacy & analytics; the
    preference is read before React mounts and persisted in `localStorage`.
  - **No consent prompt** before the first capture was found in
    `genos-frontend/src` (a search for cookie or consent banners returned
    nothing). Whether that is acceptable for EU/UK visitors is `TBD (legal
    review)`.
  - **Decided (2026-11-02): keep default-on with the opt-out**, and be
    truthful about it. The Settings text no longer says "anonymous" (the data
    is tied to a user id) and says it is on by default; the privacy page
    describes the same. An opt-in prompt for regimes that require one is still
    `TBD (legal review)`.
- **DPA:** the page at <https://posthog.com/dpa> exists and is titled "DPA";
  its full text could not be read through the fetch tool, so treat it as
  `TBD` until you open it. Accepted: `TBD`.

### 3.9 GIPHY (GIF picker)

- **Receives** (`origin/views/common/gif_views.py`): the typed search term
  (or a trending request), the server's API key, limit and offset, from the
  **server** (so GIPHY sees Genos's server, not the user's browser).
- **Hotlinked media:** returned URLs point at GIPHY's CDN, so the **user's
  browser** contacts GIPHY when a GIF is shown (IP address, user agent). That
  is also why the CSP `img-src` must allow remote images (MIP-734).
- **Needed:** optional feature. `GIPHY_API_KEY` unset turns it off (the
  endpoint answers 503).
- **Not on the privacy page.** **DPA:** `TBD`.

### 3.10 GitHub (OAuth App, not a GitHub App)

- **Receives / grants:** sign-in asks `read:user` and `user:email`. "Connect
  GitHub" adds **`repo`**, full read and write on the user's private
  repositories; Genos promises read-only behaviour in application logic only
  (`origin/services/oauth/github.py`). Genos also registers a PR webhook on
  the user's repos (`origin/services/github_webhooks.py`) with a per-hook
  secret, and receives PR events at `GithubWebhookView`.
- **Stores:** the user's OAuth token, Fernet-encrypted.
- **Needed:** yes while PR linking ships. **Flag:** the scope is wider than
  the feature; GitHub Apps with per-repo read-only permissions are the narrower
  model. That is a product decision, not a quick fix.
- **Security page:** `TBD`. Also the host of the source and CI (see
  [`ASSET_INVENTORY.md`](ASSET_INVENTORY.md) §4).

### 3.11 Google OAuth and Calendar

- **Receives / grants:** sign-in `openid email profile`. "Connect calendar"
  adds `calendar.events` (read and write) and `calendar.readonly`
  (`origin/services/oauth/google.py`). Genos sends event titles, times and
  attendees it creates or updates, and reads the user's events. Multiple
  Google accounts per user are supported (api #205).
- **Stores:** tokens Fernet-encrypted.
- **Needed:** yes (feature). **Flag:** the agent's calendar tools and
  `delete_calendar_event` act through this scope; the MCP delete needs
  `allow_destructive` ([`MCP_SERVER.md`](MCP_SERVER.md) §3.3). Calendar
  summaries and attendee names are agent-visible text ([`THREAT_MODEL.md`](THREAT_MODEL.md) §5).
- **Terms:** as §3.1.

### 3.12 Google Cloud Storage and the paused GCP project

- **Receives:** the three `ai-cost-dashboard-*` crons upload cost HTML to a
  `gs://` bucket with the Vertex service account
  ([`ENVIRONMENTS.md`](ENVIRONMENTS.md)). The dashboards should hold usage
  and cost, not tenant content (`TBD`: confirm by reading one).
- **Needed:** probably not, or move the dashboards elsewhere. GCP is
  otherwise paused as of 2026-11-01. The leftover `<project>-media` bucket
  and the old service-account key file should be removed or disabled
  ([`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §8.1, closeout §4).

### 3.13 Browser push services (Apple, Google, Mozilla)

- **Receives** (`origin/services/webpush_sender.py`, `webpush_dispatch.py`):
  the push payload, which carries the actor's name, a **message excerpt**, and
  a link. The Web Push protocol encrypts the payload to the subscribing
  browser, so the push service sees the endpoint, size and timing. Endpoint
  URLs are device identifiers and are kept out of logs (MIP-622).
- **Needed:** yes (feature). No account to secure; the VAPID pair is ours.

### 3.14 WarpStream

- **Receives:** nothing from the app. It was used for 2025 experiments in
  `genos-platform/infra/deployments`; three account keys and an agent key were
  committed and are in git history.
- **Needed: no.** Revoke the keys (MIP-733), then close the account.

### 3.15 Customer-configured webhook destinations

Not a vendor, but data leaves to wherever a team owner points an endpoint:
chat, task and other event payloads, signed per endpoint
([`PUBLIC_API.md`](PUBLIC_API.md) §5). The URL is checked against internal
addresses before every request (`origin/services/outbound_url.py`,
`webhook_delivery.py`). Genos is not responsible for the destination, but it
should be named in the privacy notes as a customer-directed transfer.

---

## 4. Questionable flows, for the operator

1. **OpenAI embeddings are not disclosed publicly** and carry all indexed
   content. Disclose it, or move to Vertex (§3.2).
2. ~~**Stripe gets the account email** (MIP-767).~~ Decided 2026-11-02: it
   stays, Stripe requires it. Account deletion leaves the Stripe customer;
   decided to keep it for now and say so on the privacy page (§3.6, MIP-874).
3. ~~**PostHog is on by default and identifies users with a team name**
   (MIP-864).~~ Decided 2026-11-02: default-on with the opt-out stays; the
   team name is no longer sent (the team id is); the Settings and privacy-page
   wording is corrected. Open: remove stored `teamName` properties in PostHog,
   and the EU/UK opt-in question (§3.8).
4. **Cohere** is probably dead; delete the key if so (§3.4).
5. **The privacy page is out of date** (`genos-frontend/src/lp/PrivacyPage.tsx`).
   It lists Stripe, Google Cloud / Railway, Gemini, Claude, Tavily, PostHog
   and Resend. It omits OpenAI, Cohere, GIPHY and Google Calendar/OAuth, and
   it says "Google Cloud / Railway hosting" though production is Railway only.
   Its deletion text says to email for account deletion, but the app has an
   in-app **Delete account** (`AccountDeletionView`). A support mailbox
   (`genos.support@genosai.dev`) is published there. Tracked as MIP-863
   (draft fix: genos-frontend #554).
6. **GitHub `repo` scope** is broader than read-only PR linking needs (§3.10).
7. **Email carries message excerpts** (§3.7); consider whether the
   notification default should be an excerpt-free subject plus link.
8. **No vendor agreement is recorded in the repos.** Keep a list of accepted
   DPAs and their dates here once the operator has them.
