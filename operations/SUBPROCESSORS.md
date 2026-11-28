# Subprocessor register

One row per vendor that receives Genos data: what it gets, where it runs, how
long it keeps it, whether it trains on it, whether a DPA is in place, and who
owns the relationship. Written for MIP-2246 (security milestone MIP-2200, group
MIP-2244). It answers two questions an auditor or a customer asks: *who holds our
data?* and *does our data train your AI?*

**Refreshed 2026-11-29** (MIP-2246): the AI provider picture (section 2) was
wrong about OpenAI and incomplete about Anthropic; Have I Been Pwned, Better
Stack and the development tools were missing. Vendor pages carry the date each
was read: most were read on 2026-11-24 and **not re-read** on 11-29.

**Status: internal draft for the operator (Ken) and counsel. Nothing here is
public text.** Do not copy a row onto the privacy page or the DPA without
counsel's approval. The privacy-page rows live in
`genos-frontend/src/lp/privacyProcessors.ts`.

## How to read this page

- **Sent** is what the code passes (the module and the facts are in
  [`THIRD_PARTY_REVIEW.md`](THIRD_PARTY_REVIEW.md), checked 2026-11-01 and
  refreshed there where a later PR changed it). It is not what the vendor keeps.
- **Vendor terms** were read from the vendor's own public page on **2026-11-24**
  unless the row gives another date (the "Read" column gives the page). A fact the page does not state is written
  `not stated`, never guessed. Vendor pages change: re-read at each review. Where
  the page was only partly read, or did not load, the row says so.
- **DPA in place** means Genos has *accepted* the agreement. A public DPA link is
  not acceptance. Every "Accepted" cell below is `Ken to confirm` because no
  agreement is recorded in any repo (question Q-DPA).
- **Owner** is the person accountable for the vendor relationship and the key.
  All are Ken today (one-person company), as in
  [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).
- Never put a secret value in this file. Production provider variables were read
  by **name only** (`railway variables --service backend-django --json | jq
  'keys'`, 2026-11-24, and the declared names in `.railway/railway.ts` of
  genos-platform and genos-api, 2026-11-29): section 3.

## 1. Register

Region = where the vendor says it processes or stores data. "Genos choice" means
Genos can pick it.

| Vendor | Sent | Region | Retention at the vendor | Trains on our data? | DPA (page) | Accepted | Read |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Railway** (host) | Everything: all tenant data, all secrets as variables, logs, backups | DPA: "primary processing operations take place in the United States"; infrastructure "run on Google Cloud Platform". Cron services declare `asia-southeast1-eqsg3a`; Postgres and other services: Ken to confirm (Q-REGION) | On account deletion Railway "purges or anonymizes". Daily backups, period `not stated` in the DPA (BACKUP_RESTORE: up to 27 days). Log retention `not stated` | `not stated`; DPA s.4: no sale or sharing of personal data, use limited to the services | [railway.com/legal/dpa](https://railway.com/legal/dpa): signed by sending Railway's DocuSign form; binding on Railway's execution | Ken to confirm (Q-DPA) | DPA in full; privacy page only as a summary; the security page URL returned 404 |
| **Google Vertex AI (Gemini)** (LLM: agent, summaries, digest, judge, reranker; **production embedder**) | User question, system prompt, conversation, **tool results with tenant content** (tasks, notes, messages, PR and calendar data); **the text of every chunk Genos indexes** (chat, task, note, AI conversation text) and each search query | Cloud DPA s.10.1: any country where Google or its subprocessors have facilities, subject to location commitments; model location comes from `GEMINI_LOCATION` (name present in production, value Ken to confirm) | Prompt logging for abuse monitoring applies to Google models, **duration not stated** on the page; request-response logging "disabled by default"; caches deleted within 24 h; Search grounding logs up to 3 days. Zero retention is reached by not using those features | **No.** "Google won't use your data to train or fine-tune any AI/ML models without your prior permission or instruction" | [Cloud DPA](https://cloud.google.com/terms/data-processing-addendum), incorporated into the Google Cloud agreement (acceptance step not stated in the text read) | Ken to confirm | [Vertex data governance](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/data-governance), DPA read in part |
| **Google Gemini API (AI Studio key)** | Same as above, **only if** `GEMINI_USE_VERTEX` is off | Not applicable if Vertex is live | Paid: prompts and responses logged "for a limited period", no duration stated. Unpaid: not stated | Unpaid tier: **yes** ("improve and develop Google products", humans may read). Paid tier (billing-linked Cloud project): no | [processor terms](https://business.safety.google/processorterms/) for paid use | n/a | [terms](https://aistudio.google.com/docs/terms), effective 2026-03-23 |
| **OpenAI** (optional LLM; fallback embedder in code) | Nothing from the embedder in production (see section 2). The agent's prompts and tool results **only for a member whose saved model is a GPT model** | Project-level data residency, chosen at project creation and not changeable; embeddings: processing US, Europe (EEA + Switzerland), UAE. Which project region Genos uses: Ken to confirm | API inputs and outputs retained "up to 30 days" for abuse monitoring, then removed. Embeddings: application state none. Zero data retention possible for eligible endpoints (embeddings: yes) **only with OpenAI's prior approval** | **No** by default: "not used to train or improve OpenAI models (unless you explicitly opt in)" | [openai.com/policies/data-processing-addendum](https://openai.com/policies/data-processing-addendum/) (effective 2026-01-01); executed through OpenAI's DPA form, and the text also binds on accepting an order form or using the services | Ken to confirm | [your-data](https://developers.openai.com/api/docs/guides/your-data), [enterprise privacy](https://openai.com/enterprise-privacy/), [data residency](https://developers.openai.com/api/docs/guides/data-residency) |
| **Anthropic** (optional LLM, `CLAUDE_API_KEY`) | Same as Gemini's LLM use, **only for a member whose saved model is a Claude model** | Not stated on the pages read (the contracting entity is Anthropic Ireland for EEA, Swiss and UK customers, Anthropic PBC otherwise) | Inputs and outputs deleted "within 30 days of receipt or generation" except Files API, a zero-retention agreement, usage-policy enforcement and legal need; flagged content up to 2 years | **No:** "Anthropic may not train models on Customer Content from Services" (Commercial Terms s.B) | [DPA](https://www.anthropic.com/legal/data-processing-addendum) (effective 2025-02-24), incorporated into the Commercial Terms | Through the Commercial Terms if the account exists; Ken to confirm | [retention](https://privacy.claude.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data), [commercial terms](https://www.anthropic.com/legal/commercial-terms) |
| **Tavily** (agent web search) | The model-written search query, verbatim (egress tripwire guards it) | Not stated; the policy says some of its providers are in the United States | "the period necessary to provide and improve the Services", no fixed period | **Not stated for model training.** Policy: "we may use certain portions of your query data to improve our responses to future queries" unless the contract says otherwise | **No DPA found** on the pages read (the privacy policy mentions SCCs with its own providers) | Ken to confirm; probably none | [privacy policy](https://tavily.com/privacy) (updated 2025-11-24), docs landing page only |
| **Have I Been Pwned** (password breach check; on in production since 2026-11-24) | The first 5 characters of the SHA-1 of a password being set at signup or reset. No email, no user id, never the password; the request comes from our server | Vendor says it runs in a Microsoft Azure data centre in the western US, behind Cloudflare; no region stated for the range endpoint itself | "No identifying information about who the password belongs to is stored"; web server logs up to 31 days | `not stated`; the value sent identifies nobody | `not stated` (none found) | n/a (no account, no key) | [privacy](https://haveibeenpwned.com/Privacy), [terms](https://haveibeenpwned.com/TermsOfUse) (2026-11-29); [API](https://haveibeenpwned.com/API/v3#PwnedPasswords) read in part |
| **Stripe** | Account email, username, ids, team email and name, plan, Checkout metadata. Card data never touches Genos | Policy: transfers to the US and India; DPA s.6.1 transfers to Stripe, LLC in the US | No fixed period: "as long as we continue to provide the Services", then as law, fraud and accounting require. Kept after Genos account deletion by decision MIP-874 | **Yes, for its own services:** Stripe says it trains models "to power our Services and protect against fraud". Not our content, but billing identifiers | [stripe.com/legal/dpa](https://stripe.com/legal/dpa), incorporated by reference (the English DPA was not read: the page served the Japanese locale; the privacy policy was read at [stripe.com/en-jp/privacy](https://stripe.com/en-jp/privacy)) | Ken to confirm | privacy policy in English; DPA not read in English |
| **Resend** (email) | Recipient, subject, HTML and text body (message excerpts, task and note titles, sign-up, reset and invite mails, ops alerts), unsubscribe headers | DPA: "primary processing operations take place in the United States"; no region choice stated | Email data kept **30 days** on all plans (content, metadata, logs); deleted within 90 days of account termination; backups not stated | `not stated` | [resend.com/legal/dpa](https://resend.com/legal/dpa), attached to the Terms and binding when the Terms are accepted | Through the Terms; Ken to confirm | DPA in full; [quotas and limits](https://resend.com/docs/knowledge-base/account-quotas-and-limits) |
| **PostHog** (analytics, consent-gated) | After "Accept" only: pageviews (path), identify(user id, team id, role), funnel events; client IP discarded | Frontend host comes from `VITE_POSTHOG_HOST`: which cloud (EU Frankfurt or US) Ken to confirm (Q-REGION). EU Cloud is hosted in Frankfurt | Logs 14 days; AI event prompts and outputs 30 days; backups about 2 weeks (events) and 12 months (app data); data cleared within 30 days of account deletion; event retention depends on plan | `not stated` on the storage page; **DPA text not retrieved** | [posthog.com/dpa](https://posthog.com/dpa): the page exists, but its text was not read | Ken to confirm | [data storage](https://posthog.com/docs/privacy/data-storage) |
| **GIPHY** (GIF search) | Typed search term from our server; users' browsers fetch media directly from GIPHY's CDN (IP, user agent) | `not stated` | `not stated` | `not stated` | **Not read**: GIPHY's support pages returned 403 | Ken to confirm; probably none | none loaded |
| **GitHub** (App and OAuth) | OAuth identity; installation metadata and repository, PR, check and issue data under read-only permissions. No code access | Privacy statement: "your local region, the United States, and other countries" | Account lifetime and contractual need; no fixed period for logs or backups | Controller purposes include "training models" for GitHub's own account data. Not verified for data covered by the DPA | Data Protection Agreement at github.com/customer-terms/github-data-protection-agreement (the DPA text itself was not read) | Ken to confirm | [general privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement) (effective 2026-04-27) |
| **Google OAuth and Calendar** | Sign-in identity; calendar events Genos reads or writes | As Google Cloud above | As Google Cloud above | No for Cloud customer data (see Vertex) | [Cloud DPA](https://cloud.google.com/terms/data-processing-addendum) (whether OAuth sign-in falls under it: Ken or counsel to confirm) | Ken to confirm | see Google rows |
| **Google Cloud Storage** (AI cost dashboards, totals only) | Cost and usage HTML pages; no tenant content, no per-user spend (MIP-1791) | Singapore, per the standing region rule | Bucket lifecycle rule 400 days. DPA: deletion within 180 days after a request | No (processing limited to providing the service) | [Cloud DPA](https://cloud.google.com/terms/data-processing-addendum); whether Cloud Storage is named in its product list was not confirmed | Ken to confirm | DPA read in part |
| **Cloudflare** | DNS records for `genosai.dev` and registrar data. **No traffic is proxied** as far as the repos record. Decision D3 (2026-11-24) approved proxying the app and API: when that is switched on, Cloudflare sees all web and API traffic, and this row, the privacy page and Genos's DPA need updating first | DPA: processing "may" occur outside the EEA, Switzerland and the UK | On termination, deleted or returned at the customer's choice | `not stated` (marketing and advertising use is excluded) | [Cloudflare customer DPA](https://www.cloudflare.com/cloudflare-customer-dpa/) (v6.4, effective 2026-04-03); forms part of the main agreement | Ken to confirm | DPA read in part |
| **Better Stack** (log archive and status page, decision D8). **Not live:** no `BETTERSTACK_*` variable is declared | When switched on: backend-django's log lines, already redacted (`apis/log_shipping.py`) | DPA: may process "in the United States of America and other locations"; privacy page: "primarily in the European Union". No log region choice stated on these pages | Not stated as a period; Genos plans 90 days ([runbook](LOG_ARCHIVE_AND_STATUS_PAGE.md)). DPA s.8: return or destroy on termination | `not stated`. Its subprocessor list includes OpenAI ("AI services"); whether customer data goes there is not stated | [DPA](https://betterstack.com/dpa) (2025-02-25), applies to the customer named on an ordering document | Not accepted: no account yet (MIP-2296) | [DPA](https://betterstack.com/dpa), [schedules](https://betterstack.com/dpa/schedules), [privacy](https://betterstack.com/privacy) (2026-11-29) |
| **Browser push services** (Apple, Google, Mozilla) | Web Push payload, encrypted to the subscribing browser; the service sees endpoint, size, timing | Vendors' own | Vendors' own | n/a | None (no Genos account at these services) | n/a | not read |
| **Customer-chosen webhook URLs** | Event payloads a team owner points at | Customer's choice | Customer's | Customer's | Not a vendor; named as a customer-directed transfer | n/a | n/a |
| ~~**Cohere**~~ | Not used in production (see section 2) | n/a | n/a | n/a | n/a | n/a | n/a |
| ~~**WarpStream**~~ | Nothing now | n/a | n/a | n/a | n/a | n/a | n/a |

### The honest answer to "does our data train your AI?"

For the providers that can see **customer content** (the LLM and the embedder),
the vendors' own pages say they do **not** train on API data by default: Google on
Vertex, OpenAI's API, and Anthropic's commercial API. Two caveats an honest
answer must carry:

1. **Which route is live decides it for Google.** The Gemini API on the
   unpaid tier does use submitted content to improve Google's products. Vertex
   does not. Production appears to be on Vertex (section 2), which is the safe
   one. Confirm (Q-GEMINI).
2. **Not training is not not keeping.** OpenAI keeps API data up to 30 days and
   Anthropic up to 30 days (longer if flagged) for abuse monitoring; Google's
   Vertex abuse-monitoring period is not stated. These are the vendors' terms,
   not Genos controls. A zero-retention agreement exists at OpenAI (prior
   approval needed) and Anthropic but is not in place unless Ken says so.

Tavily's query text may be reused to improve its responses (its policy). The
agent's search query is the only thing sent. Stripe and GitHub use their own
account data for their own models; neither receives customer content.

## 2. Which AI providers production uses

| Use | Provider | How we know | Confidence |
| --- | --- | --- | --- |
| Agent, summaries, reranker, query rewrite, judge sampling (default) | **Google Gemini on Vertex AI**, default model `gemini-4-hydrogen` (`apis/settings.py`; a `GEMINI_MODEL` variable can override it) | `GEMINI_API_KEY` is not declared, so the AI Studio route has no key. `LLM_PROVIDER=gemini` and `GEMINI_USE_VERTEX=true` were recorded from `backend-django` on 2026-11-14 and 11-21 ([Genos note of 2026-11-21](https://app.genosai.dev/workspace/tasks/project/1/task/2232), MIP-1248) | Recorded earlier, **values not re-read** (Q-GEMINI, Q-LLM) |
| Search index and query embeddings | **Google Vertex AI**, `gemini-embedding-001` | `EMBEDDING_PROVIDER=vertex` recorded in the same place; the live privacy page says OpenAI was not used for embeddings as of 2026-11-21 (`genos-frontend/src/lp/privacyProcessors.ts`). The code default is `openai`, so an unset variable would silently move every chunk to OpenAI | Recorded earlier, not re-read (Q-EMBED) |
| A member's own model choice | **Anthropic** (Claude) or **OpenAI** (GPT), direct to their APIs, not through Vertex | `CLAUDE_API_KEY` and `OPENAI_API_KEY` are declared; `apis/llm_models.yaml` lists models of both. The settings picker greys both out as "Available soon" (`HELD_BACK_PROVIDERS` in `SettingsModal.tsx`), but that is a screen rule only: **the API still accepts them**, and a member who already saved one keeps it | Code read 2026-11-29. Whether any member has one saved was not counted (Q-LLM2) |
| Web search | **Tavily** | key declared | Live |
| Re-ranking by Cohere | **Not used** | no `COHERE_API_KEY`, no `RAG_RERANKER_PROVIDER` | Confirmed by names |

The scheduled-job services (`schedule-tick`, `opensearch-reindexer`) hold the
same provider settings for the jobs they run (`genos-api/.railway/railway.ts`).
The Gemini location was recorded as the `global` endpoint in an earlier session,
so **AI processing is not tied to the Singapore region**; not re-read.

## 3. Production provider variables (names only)

`backend-django` was read on **2026-11-24** with `railway variables --service
backend-django --json | jq keys` (names, never values). On **2026-11-29** the
names declared in the two `.railway/railway.ts` files were checked instead
(`preserve()` entries; a variable set but not declared would be deleted by the
next apply, so the files are kept in step). No value was read on either day by
this task.

| Question | What the names show | Conclusion |
| --- | --- | --- |
| Which Gemini route? | `GEMINI_USE_VERTEX`, `GEMINI_PROJECT`, `GEMINI_LOCATION`, `GEMINI_SA_BASE64` and `GEMINI_SERVICE_ACCOUNT_FILE` are set. **`GEMINI_API_KEY` is not set.** | The AI Studio route needs that key, so the Gemini LLM is on **Vertex** (code default is the AI Studio route, so this was worth checking). Value of `GEMINI_USE_VERTEX` is not read: Q-GEMINI |
| Is Cohere live? | `COHERE_API_KEY` **is not set**; `RAG_RERANKER_PROVIDER` **is not set** (code default `llm`) | **Cohere is not used.** The stale line in THIRD_PARTY_REVIEW about a dead `COHERE_API_KEY` secret is already resolved: nothing to delete in Railway |
| Which LLM? | `LLM_PROVIDER` is set (value not read; code default `gemini`). `CLAUDE_API_KEY`, `CLAUDE_MODEL` and `CLAUDE_MAX_TOKENS` are set | Anthropic may be live. Q-LLM |
| Which embedder? | `EMBEDDING_PROVIDER` is set (value not read; code default `openai`). Both `OPENAI_API_KEY` with `OPENAI_EMBEDDING_MODEL` and `VERTEX_EMBEDDING_MODEL` are set | Cannot tell from names. This is the largest content flow: Q-EMBED |
| Web search | `TAVILY_API_KEY` set | Tavily is live |
| GIFs | `GIPHY_API_KEY` set | GIPHY is live |
| Email | `EMAIL_BACKEND`, `RESEND_API_KEY`, `ANYMAIL_RESEND_SIGNING_SECRET` set | Resend is live (backend value not read) |
| Billing | `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` and price ids set | Stripe is live |
| GitHub | `GITHUB_APP_ENABLED` set | The App route exists; its value was not read |
| Push | `WEBPUSH_VAPID_*` set | Web Push is live |
| Password breach check | `PASSWORD_BREACH_CHECK` declared | On: set to `1` on 2026-11-24 (recorded on MIP-2238) |
| Log archive | no `BETTERSTACK_*` | Better Stack not live (2026-11-29) |
| Cost reports | `AI_COST_ARCHIVE_URI` on the three `ai-cost-dashboard-*` jobs | Google Cloud Storage is still written to (totals only) |
| WarpStream | no variable | Nothing in production |

## 4. Tools used to build and run Genos

Not subprocessors by design (they are not meant to receive customer content),
but a questionnaire asks about them and an agent with operator logins could
reach customer data. Listed so nobody forgets them.

| Tool | What it sees | Open point |
| --- | --- | --- |
| **GitHub** (source, CI, issues of the `genos-tech` repos) | Source code, CI logs. No production data by design | Plan and 2FA enforcement: [`02-access-control.md`](../compliance/02-access-control.md) |
| **AI coding agents** (Claude Code, Anthropic), on the operator's machines | Source code, task text, command output. They run with the operator's logins, so production output is possible; the rule is no production writes and counts only ([policy 03](../compliance/03-change-management-and-secure-development.md)) | Which Anthropic account terms apply (consumer plans and commercial terms differ on training): Q-DEVAI |
| **Genos itself** (the team's own board) | Work notes and tasks | Same data handling as any customer |

**Customer-directed connections** are not Genos subprocessors either: an AI app a
member connects over MCP (Claude, ChatGPT), webhooks, and API keys send data
where the member chose.

## 5. Questions for Ken (yes / no)

Answer in MIP-2246; they are listed on MIP-1861 too. Until answered, the rows
above say "recorded earlier" or "Ken to confirm" and nothing public changes.

| Id | Question |
| --- | --- |
| Q-GEMINI | Is `GEMINI_USE_VERTEX` still `true` on `backend-django` (and the two job services)? |
| Q-LLM | Is `LLM_PROVIDER` still `gemini`? |
| Q-LLM2 | Should Claude and GPT stay accepted by the API while the picker holds them back? (If no, that is a code change.) |
| Q-EMBED | Is `EMBEDDING_PROVIDER` still `vertex`? |
| Q-REGION-DB | Are Postgres and the uploads volume in Singapore? (The volume declares `asia-southeast1-eqsg3a`; Postgres is not in the files.) |
| Q-REGION-PH | Is PostHog on the EU cloud? (No means US.) |
| Q-DPA | Have you accepted each DPA in section 1 (Railway DocuSign, OpenAI form, Google, Stripe, Resend, Anthropic, Cloudflare)? Please add the dates. |
| Q-ZDR | Is 30-day retention at OpenAI and Anthropic acceptable (no zero-retention request)? |
| Q-TAVILY | Keep web search without a Tavily DPA? |
| Q-GIPHY | Keep the GIF picker although no GIPHY terms could be read? |
| Q-DEVAI | Are the coding agents' Anthropic accounts set so that content is not used for training? |

Follow-ups for counsel, not for this page: whether the privacy page must name
Have I Been Pwned, whether Genos's own DPA draft must list these subprocessors,
and what changes when Cloudflare proxies traffic and Better Stack goes live.

## 6. Review rules

- Re-read every vendor page and refresh the "Read" dates **at least once a
  year** and whenever a vendor is added or a provider variable changes.
- A new vendor needs a row here **before** its key goes into Railway (add it to
  `SECRETS_INVENTORY.md` in the same PR).
- When a vendor is removed, strike the row and record the date and what was
  deleted at the vendor.
- Production variables are checked by name only.
