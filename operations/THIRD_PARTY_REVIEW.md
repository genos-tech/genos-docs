# Third-party review

For each processor Genos sends data to: what it receives (checked in the code
on `main`, 2026-11-01), where its security or DPA page is, and whether Genos
still needs it. Written for MIP-729.

**Rules for this page.**

- *Receives* is what the code passes, with the module. It is not what the
  vendor keeps; vendor retention and training terms are in
  [`SUBPROCESSORS.md`](SUBPROCESSORS.md).
- A **DPA / security page** is given only where the page was opened on
  2026-11-01 and confirmed to be what it says. A link that opens is not a
  signed agreement: acceptance status per vendor is kept in Genos
  (MIP-2246).
- Which of the optional providers is **live in production** depends on
  Railway variables (`LLM_PROVIDER`, `EMBEDDING_PROVIDER`,
  `RAG_RERANKER_PROVIDER`, `GEMINI_USE_VERTEX`, `EMAIL_BACKEND`, and the
  presence of each `*_API_KEY`). The code defaults are given. Reading the
  **names** (not values) on `backend-django` settles it: `railway variables
  --service backend-django` prints values, so read it in the dashboard or
  filter to names, and never paste the output.
- "Needed?" is a recommendation for the operator to confirm, not a decision.

**Vendor terms, retention, training and the live providers are in [`SUBPROCESSORS.md`](SUBPROCESSORS.md) (refreshed 2026-11-29). This page keeps the code-level data flows.**

Related: [`THREAT_MODEL.md`](THREAT_MODEL.md) §6,
[`ASSET_INVENTORY.md`](ASSET_INVENTORY.md) §5,
[`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).

---

## 1. Summary

| Processor | Receives (short) | Needed? | Flag |
| --- | --- | --- | --- |
| Railway | Everything (hosts it) | Yes | Disclosure 2026-10-21 (secrets rotated 2026-11-29); any member reads all variables |
| LLM: Google Gemini (default) | Questions, retrieved workspace text, tool results | Yes | Vertex in production ([`SUBPROCESSORS.md`](SUBPROCESSORS.md) section 2) |
| Embeddings: Google Vertex in production (code default is OpenAI) | **Every indexed chunk** of tenant content, and search queries | Yes, or move to Vertex | Largest content flow. Production recorded as `vertex` on 2026-11-21 ([`SUBPROCESSORS.md`](SUBPROCESSORS.md) section 2) |
| LLM: Anthropic | Same as Gemini, if selected | Optional | Key idle in production ([`SUBPROCESSORS.md`](SUBPROCESSORS.md) section 3) |
| Cohere | Query + snippets, only if selected | **Probably not** | Not set in production (2026-11-29) |
| Tavily | The agent's web-search query | Yes, while the web tool ships | Sends the query outside Genos; egress guard (`egress.py`) |
| Stripe | Account email, name, ids, plan | Yes | MIP-767 decided: the email stays (Stripe requires it). Account deletion does not touch the Stripe customer (§3.6) |
| Resend | Recipient, subject, message excerpts | Yes | Excerpts, not only addresses |
| PostHog | User id, team id, role, page path (the team name is no longer sent, MIP-864), and six product events with no content, only from people who accepted the text that names them (MIP-3333) | Questionable | **Off until the visitor accepts** (banner on marketing pages, one prompt in the app; Settings to change). Nothing loads or is stored before Accept (§3.8) |
| GIPHY | Search term; users' browsers fetch the media | Optional feature | Browser contacts GIPHY's CDN directly |
| GitHub | OAuth identity; with "connect": `repo` scope | Yes (feature) | Broad scope, read-only by app logic only |
| Google OAuth and Calendar | Identity; calendar events | Yes (feature) | Read/write scope |
| Web Push services | Encrypted push payloads | Yes (feature) | Payload carries a message excerpt |
| Cloudflare | DNS and registration; proxy for the web app and API (all their traffic, since 2026-12-11); Turnstile on the password forms (browser signals, including the IP address) | Yes | Turnstile switched on 2026-11-29 |
| Google Cloud Storage | AI cost dashboards | Probably not | GCP paused; see §3.12 |
| WarpStream | Nothing now | **No** | Old keys revoked 2026-11-29; account clean-up tracked in Genos |
| LiveKit | Huddle voice, camera and shared screen; IP address; random ids | Yes (feature) | **Switched off** (`HUDDLES_ENABLED`): nothing is sent yet (§3.16) |
| Customers' webhook URLs | Chat and task payloads, by their choice | By design | Not a vendor |

---

## 2. Hosting

### 2.1 Railway

- **Receives:** everything: all tenant data, all secrets (as variables), logs.
  It is the only production host.
- **Needed:** yes.
- **Flags:**
  - 2026-10-21 disclosure: variables may have been read; production secrets
    were rotated on 2026-11-29 ([`THREAT_MODEL.md`](THREAT_MODEL.md) §1).
  - Encryption at rest: Railway states AES-256 for volumes and backups (docs, read
    2026-11-24); the SOC 2 request is drafted in
    [`RAILWAY_ATTESTATION_REQUEST.md`](RAILWAY_ATTESTATION_REQUEST.md).
  - Backup schedule and retention: [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md) §6.
    Log retention: open item, tracked in Genos.
  - Region: [`SUBPROCESSORS.md`](SUBPROCESSORS.md) (Q-REGION-DB). It matters for the transfer questions in
    [`INCIDENT_RESPONSE.md`](INCIDENT_RESPONSE.md) §7.
- **DPA:** <https://railway.com/legal/dpa> (opened; titled as a Data
  Processing Addendum).

### 2.2 Cloudflare

- **Receives:** DNS records for `genosai.dev`; registrar data. Since 2026-12-11, as the **proxy** for
  `genosai.dev` and `api.genosai.dev`, all web and API traffic, including client IP addresses. Since 2026-11-29, **Turnstile** on the sign-up,
  sign-in and password-reset forms: the visitor's browser sends Cloudflare
  technical signals, including the IP address; the API sends only the one-use
  token (`origin/services/turnstile.py`).
- **Needed:** yes. **DPA / security page:** see
  [`SUBPROCESSORS.md`](SUBPROCESSORS.md).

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
  the surviving GCP project's service account. Production uses Vertex
  ([`SUBPROCESSORS.md`](SUBPROCESSORS.md) section 2). The routes fall under
  different terms.
- **Needed:** yes (the agent).
- **Flags:** the public privacy page says AI is "via business-tier APIs …
  that do not train on your data". Vendor agreement: open item, tracked in
  Genos (MIP-2246).
- **DPA:** Google Cloud's addendum, confirmed to open:
  <https://cloud.google.com/terms/data-processing-addendum> (titled "Cloud
  Data Processing Addendum (Customers)"). Vertex runs under Google Cloud terms.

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
- **DPA:** see [`SUBPROCESSORS.md`](SUBPROCESSORS.md).

### 3.3 LLM provider: Anthropic (optional, `CLAUDE_API_KEY`)

- **Receives:** the same as §3.1 when selected (`origin/search_engine/llm/claude_client.py`).
- **Needed:** if no model is routed to it, remove `CLAUDE_API_KEY` and
  delete the account. The privacy page names it.
- **DPA:** see [`SUBPROCESSORS.md`](SUBPROCESSORS.md).

### 3.4 Reranker: Cohere (optional)

- **Receives** (`origin/search_engine/reranker.py`): the search query and, per
  candidate, **title plus a truncated snippet**, up to 100 documents per call,
  but only when `RAG_RERANKER_PROVIDER=cohere`. The code default is `llm`
  (§3.1).
- **Needed:** probably not. `COHERE_API_KEY` is not set in production
  (2026-11-29, [`SUBPROCESSORS.md`](SUBPROCESSORS.md) section 3).
- **Not on the privacy page.** **DPA:** see
  [`SUBPROCESSORS.md`](SUBPROCESSORS.md).

### 3.5 Tavily (web search)

- **Receives** (`origin/search_engine/agent/tools/web_search.py`): the
  model-written `query` string, `search_depth="advanced"`, result count. It
  **leaves Genos verbatim**, so it is an exfiltration channel if the model is
  steered. Guard: `origin/search_engine/agent/egress.py` refuses a query that
  repeats a long run of retrieved text or an email, URL or long id the user
  did not type. Open items: [`THREAT_MODEL.md`](THREAT_MODEL.md) §5.
- **Needed:** yes while the agent offers live web search. The cheapest
  mitigation is `AGENT_DISABLED_TOOLS=search_web`
  ([`ROLLBACK.md`](ROLLBACK.md) §1).
- **DPA / security page:** see [`SUBPROCESSORS.md`](SUBPROCESSORS.md).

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
  agreement).

### 3.7 Resend (email)

- **Receives** (`origin/services/email.py`, `email_enqueue.py`,
  `email_notify_send.py`): recipient address, subject, HTML and text body, and
  `List-Unsubscribe` headers. Bodies include **truncated message text**
  (`body_text`) for chat notifications, task and note titles and links, the
  sign-up, reset and invite mails, and the operator's own alert
  emails (alert summaries to `OPS_ALERT_EMAIL`). Inbound: bounce and
  complaint webhooks, verified with `ANYMAIL_RESEND_SIGNING_SECRET`
  (`origin/signals/email_suppression_signals.py`).
- **Needed:** yes (verification, reset, alerts).
- **Flags:** content excerpts leave Genos by email, readable by anyone with
  the recipient's mailbox or the Resend log. Per-category opt-outs exist.
  The sending domain's SPF, DKIM and DMARC records were added and checked on
  2026-12-11 (MIP-2686, [`EMAIL_DOMAIN_SETUP.md`](EMAIL_DOMAIN_SETUP.md)).
- **DPA:** <https://resend.com/legal/dpa> (opened; "Data Processing
  Addendum").

### 3.8 PostHog (analytics)

Consent-gated in code since genos-frontend [#1051](https://github.com/genos-tech/genos-frontend/pull/1051), [#1055](https://github.com/genos-tech/genos-frontend/pull/1055), [#1064](https://github.com/genos-tech/genos-frontend/pull/1064) and [#1065](https://github.com/genos-tech/genos-frontend/pull/1065) (all merged 2026-11-20 and 2026-11-21). This section describes `genos-frontend` `origin/main` as of 2026-11-21. The banner and prompt wording is still draft (see Flags).

- **Before "Accept" (marketing pages and the app):** the library is not loaded, and there is no PostHog request, cookie or web storage. `AnalyticsRouteGate.tsx` calls `analytics.startWithConsent()` / `analytics.init()` only when the stored choice says "accepted"; `analytics.ts` `start()` returns early otherwise. The only record kept is the choice itself, `genos-marketing-consent:v1` = `{ "choice": "accepted" | "rejected", "v": 1 | 2 }` (`services/consentStorage.ts`): no identifier, no date; `v` 2 is the text that names the product events, which both banners and the Settings switch show. The Settings preference `genos-analytics-preferences:v1` = `{ enabled }` is written when the choice changes (`chooseConsent`, `services/marketingConsent.ts`).
- **What is sent after "Accept"**, from the events the code emits:
  - Marketing pages (`services/marketingFunnel.ts`): `$pageview` (`path`, `lang`); `cta_clicked` (`cta` name from a `data-cta` attribute, `page`, `lang`, sent with `sendBeacon`); `signup_completed` (`method`: email, invite, google, github or oauth; no email, name or id).
  - The app: `$pageview` with `path` only (`hooks/common/useAnalyticsPageviews.ts`); `identify(userId, { teamId, role })` (`hooks/common/useAnalyticsIdentity.ts`; the team name is no longer sent, MIP-864 / genos-frontend #573; already-stored `teamName` properties stay in PostHog until removed in its dashboard, operator); the demo-funnel events `demo_started`, `demo_completed`, `demo_start_failed` (`services/demoFunnel.ts`); and, since 2026-12-24 (MIP-3333), `task_created`, `note_created`, `message_sent`, `spotlight_asked`, `agent_question_answered` and `ai_app_connected` (`services/productEvents.ts`), with no properties of their own, only from people who accepted the text that names them (`v` 2), never from demo, guest or internal accounts.
  - Campaign values (first touch, `utm_source`, `utm_medium`, `utm_campaign`, `utm_content`, `utm_term`) are added only from the allow-list and length check in `services/analyticsSanitize.ts`, and only for the visit (sessionStorage `genos-first-touch-utm:v1`, cleared on Reject).
  - Autocapture and session recording are off; the library's own pageview capture is off (`capture_pageview: false`). Heatmaps, dead clicks, exceptions, performance capture, surveys, conversations, product tours and web experiments are also off on a marketing start.
- **What the library stores after "Accept"** (named from posthog-js 1.445.4 in the code comments): a random browser id (`$device_id`), a session id and window id, `$user_state`, a rate-limit counter, and SDK debug fields. Cookie and web storage use `ph_<key>_posthog` and related keys (`persistence: "localStorage+cookie"`). Turning analytics off or rejecting deletes them (`analytics.forgetStoredIdentifiers`). The landing URL and referrer are not kept in the browser (`save_referrer: false`, `save_campaign_params: false`, and `$client_session_props` removed after each capture; MIP-1778, MIP-1798). Feature flags are off (`advanced_disable_flags: true`, no `/flags/` request; MIP-1798).
- **Sanitizer (`before_send`, `services/analyticsSanitize.ts`):** a URL loses its query string and hash; a referrer is cut to its origin; campaign parameters the library lifts from the address, and the browser language and timezone, are dropped (MIP-1741). A marketing start also drops the device fields: user agent, browser, OS, device type, screen and viewport size, page title (`sanitizeMarketingCaptureResult`). In the app the device fields are still sent (`sanitizeCaptureResult`); the privacy page does not list them, and the request address is seen by PostHog's server.
- **The consent UI:**
  - Marketing pages: `ConsentBanner` (`lp/kit/ConsentBanner.tsx`), a region above the header, shown while no choice is stored and analytics is not switched off (`consentNeeded()`, read in `lp/kit/LpShell.tsx`). Accept and Reject have the same size. A footer control in `LpShell.tsx` reopens the choice.
  - The app: `AnalyticsConsentPrompt` (`components/layout/AnalyticsConsentPrompt.tsx`, MIP-1781, genos-frontend #1065) asks once, on the first app load with no stored choice; it is a region, not a dialog. Settings > Privacy & analytics changes it at any time. Its own comment records the rule: analytics is off until "Accept", for everyone, with no location lookup.
  - The strings in both are draft (`TODO(copy)`). Counsel's wording and the privacy-page row are pending (MIP-1800); the code strings are not approved text.
- **Performance recorder** (`services/perf/startPerfRecorder.ts`, MIP-957, started in `App.tsx`): sends a few timing numbers to the API's `/client-perf/` with the access token, not to PostHog. It sends only while `analytics.isEnabled()` is true, which needs a stored "accepted" and the switch on (`analytics.ts`). It follows the PostHog switch: off until Accept.
- **Needed:** questionable. It measures the demo and marketing funnels; nothing in the product depends on it. Unset `VITE_POSTHOG_KEY` or `VITE_POSTHOG_HOST` and it is off entirely (`analytics.ts` `isConfigured()`).
- **Flags:**
  - **Changed:** the 2026-11-02 decision (default on with an opt-out) no longer holds. Analytics is off until "Accept", on the marketing pages and in the app. A Settings "off" still wins.
  - Open, not decided here: the banner and prompt wording and the privacy-page row (counsel pending, MIP-1800). Whether route paths embed ids is tracked in Genos.
- **Storage and host:** `localStorage+cookie`. The host comes from `VITE_POSTHOG_HOST`; the live value is in [`SUBPROCESSORS.md`](SUBPROCESSORS.md).
- **DPA:** the page at <https://posthog.com/dpa> exists and is titled "DPA"; its full text was not read.

### 3.9 GIPHY (GIF picker)

- **Receives** (`origin/views/common/gif_views.py`): the typed search term
  (or a trending request), the server's API key, limit and offset, from the
  **server** (so GIPHY sees Genos's server, not the user's browser).
- **Hotlinked media:** returned URLs point at GIPHY's CDN, so the **user's
  browser** contacts GIPHY when a GIF is shown (IP address, user agent). That
  is also why the CSP `img-src` must allow remote images (MIP-734).
- **Needed:** optional feature. `GIPHY_API_KEY` unset turns it off (the
  endpoint answers 503).
- **Not on the privacy page.** **DPA:** see [`SUBPROCESSORS.md`](SUBPROCESSORS.md).

### 3.10 GitHub (GitHub App for repositories, OAuth App for sign-in)

Counsel approved the privacy wording for this row as drafted (Ken, 2026-11-23, MIP-2091). It is the
"GitHub" row of `genos-frontend/src/lp/privacyProcessors.ts` (Japanese and English); the facts
behind it are below. The migration from the old connection is in
[`GITHUB_APP_MIGRATION_RUNBOOK.md`](GITHUB_APP_MIGRATION_RUNBOOK.md).

- **Receives / grants:** sign-in asks `read:user` and `user:email` (the OAuth App).
  "Connect GitHub" installs the **Genos GitHub App** on the repositories the person
  chooses (their account or an organization they belong to): read-only permissions
  Metadata, Pull requests, Checks, Commit statuses, Issues and, for organizations,
  Members. **No code access and no write permission.** PR events arrive at the
  App's one webhook (no hook is created on the person's repositories). For an
  organization Genos asks GitHub whether the person is an active member (an
  administrator for the first connection) to decide whether they may link it; only the
  resulting link is stored.
- **Stores:** the installation (number, account or organization name and type, the
  names of the repositories it covers, the linked Genos team, who linked it and
  when); the person's App access token (about 8 hours) and refresh token (about 6
  months), both Fernet-encrypted. One-hour installation tokens are minted on demand and
  only held in an encrypted cache.
- **Legacy (being retired, runbook phases 2 to 4):** the old OAuth `repo` grant
  (`origin/services/oauth/github.py`) and the per-repo hooks Genos registered
  with it (`origin/services/github_webhooks.py`).
- **Needed:** yes while PR linking ships. The App's permissions are per
  repository and read-only.
- **Security page:** see [`SUBPROCESSORS.md`](SUBPROCESSORS.md). Also the host of the source and CI (see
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
  and cost, not tenant content. Since MIP-1791 they are totals only (no user
  ids; `--by-user` is refused with `--archive-dir`) and the bucket has a
  400-day lifecycle rule plus a one-time purge of older pages that carried
  per-user spend (`genos-platform/infra/gcp/README.md`).
- **Needed:** probably not, or move the dashboards elsewhere. GCP is
  otherwise paused as of 2026-11-01. The leftover `<project>-media` bucket
  and key clean-up are tracked in Genos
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
- **Needed: no.** The old keys were revoked on 2026-11-29 (MIP-733); account
  clean-up is tracked in Genos.

### 3.15 Customer-configured webhook destinations

Not a vendor, but data leaves to wherever a team owner points an endpoint:
chat, task and other event payloads, signed per endpoint
([`PUBLIC_API.md`](PUBLIC_API.md) §5). The URL is checked against internal
addresses before every request (`origin/services/outbound_url.py`,
`webhook_delivery.py`). Genos is not responsible for the destination, but it
should be named in the privacy notes as a customer-directed transfer.

### 3.16 LiveKit (huddles)

Checked in the code on `main`, 2026-12-24. **Switched off** (`HUDDLES_ENABLED`):
every huddle route answers 404 and nothing calls LiveKit.

- **Receives from the browser** (`genos-frontend/src/features/huddle/huddleRoom.ts`,
  the only user of `livekit-client`): the microphone, and the camera and shared
  screen when turned on (a shared screen without its sound). The connection
  also carries the IP address and the client library's technical details
  (browser, operating system, device model). No track names, metadata or data
  messages are set.
- **Receives from the API** (`origin/services/livekit.py`): the room name
  `huddle-<random id>`, the room's limits, and in the join token a random id per
  participant and call. No name, email address, chat name or user id. The token
  allows microphone, camera and screen only, and no data messages.
- **Sends back:** signed events (room and participant ids) to
  `api/v3/huddles/webhook/`.
- **Not done:** no recording, egress or transcription is called. The media is
  encrypted in transit and LiveKit's servers can decrypt it to relay it (not end
  to end).
- **Kept by Genos:** who was in which huddle and when
  ([`DATA_MAP.md`](DATA_MAP.md)).
- **Needed:** yes, while huddles ship. **DPA / security page:** see
  [`SUBPROCESSORS.md`](SUBPROCESSORS.md).
- **At switch-on:** the privacy page row and the retention variable go live with
  it (MIP-3535).

---

## 4. Questionable flows, for the operator

1. **OpenAI embeddings are not disclosed publicly** and carry all indexed
   content. Disclose it, or move to Vertex (§3.2).
2. ~~**Stripe gets the account email** (MIP-767).~~ Decided 2026-11-02: it
   stays, Stripe requires it. Account deletion leaves the Stripe customer;
   decided to keep it for now and say so on the privacy page (§3.6, MIP-874).
3. ~~**PostHog is on by default and identifies users with a team name**
   (MIP-864).~~ Decided 2026-11-02: default-on with the opt-out; the team name
   is no longer sent (the team id is). Superseded in code by the consent gate
   (§3.8): analytics is off until Accept. Open: remove stored `teamName`
   properties in PostHog; the banner and prompt wording (counsel, MIP-1800).
4. ~~**Cohere**~~ Not set in production (2026-11-29, §3.4).
5. **The privacy page is out of date** (`genos-frontend/src/lp/PrivacyPage.tsx`).
   It lists Stripe, Google Cloud / Railway, Gemini, Claude, Tavily, PostHog
   and Resend. It omits OpenAI, Cohere, GIPHY and Google Calendar/OAuth, and
   it says "Google Cloud / Railway hosting" though production is Railway only.
   Its deletion text says to email for account deletion, but the app has an
   in-app **Delete account** (`AccountDeletionView`). A support mailbox
   (`genos.support@genosai.dev`) is published there. Tracked as MIP-863
   (draft fix: genos-frontend #554).
6. **GitHub:** the GitHub App replaces the old `repo` grant (§3.10); the
   remaining migration is tracked in Genos.
7. **Email carries message excerpts** (§3.7); consider whether the
   notification default should be an excerpt-free subject plus link.
8. **Vendor agreements:** open item, tracked in Genos (MIP-2246).
