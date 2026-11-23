# Subprocessor register

One row per vendor that receives Genos data: what it gets, where it runs, how
long it keeps it, whether it trains on it, whether a DPA is in place, and who
owns the relationship. Written for MIP-2246 (security milestone MIP-2200, group
MIP-2244). It answers two questions an auditor or a customer asks: *who holds our
data?* and *does our data train your AI?*

**Status: internal draft for the operator (Ken) and counsel. Nothing here is
public text.** Do not copy a row onto the privacy page or the DPA without
counsel's approval. The privacy-page rows live in
`genos-frontend/src/lp/privacyProcessors.ts`.

## How to read this page

- **Sent** is what the code passes (the module and the facts are in
  [`THIRD_PARTY_REVIEW.md`](THIRD_PARTY_REVIEW.md), checked 2026-11-01 and
  refreshed there where a later PR changed it). It is not what the vendor keeps.
- **Vendor terms** were read from the vendor's own public page on **2026-11-24**
  (the "Read" column gives the page). A fact the page does not state is written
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
  'keys'`, 2026-11-24): section 2.

## 1. Register

Region = where the vendor says it processes or stores data. "Genos choice" means
Genos can pick it.

| Vendor | Sent | Region | Retention at the vendor | Trains on our data? | DPA (page) | Accepted | Read |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Railway** (host) | Everything: all tenant data, all secrets as variables, logs, backups | DPA: "primary processing operations take place in the United States"; infrastructure "run on Google Cloud Platform". Cron services declare `asia-southeast1-eqsg3a`; Postgres and other services: Ken to confirm (Q-REGION) | On account deletion Railway "purges or anonymizes". Daily backups, period `not stated` in the DPA (BACKUP_RESTORE: up to 27 days). Log retention `not stated` | `not stated`; DPA s.4: no sale or sharing of personal data, use limited to the services | [railway.com/legal/dpa](https://railway.com/legal/dpa): signed by sending Railway's DocuSign form; binding on Railway's execution | Ken to confirm (Q-DPA) | DPA in full; privacy page only as a summary; the security page URL returned 404 |
| **Google Vertex AI (Gemini)** (LLM: agent, summaries, digest, judge; reranker `llm`) | User question, system prompt, conversation, **tool results with tenant content** (tasks, notes, messages, PR and calendar data) | Cloud DPA s.10.1: any country where Google or its subprocessors have facilities, subject to location commitments; model location comes from `GEMINI_LOCATION` (name present in production, value Ken to confirm) | Prompt logging for abuse monitoring applies to Google models, **duration not stated** on the page; request-response logging "disabled by default"; caches deleted within 24 h; Search grounding logs up to 3 days. Zero retention is reached by not using those features | **No.** "Google won't use your data to train or fine-tune any AI/ML models without your prior permission or instruction" | [Cloud DPA](https://cloud.google.com/terms/data-processing-addendum), incorporated into the Google Cloud agreement (acceptance step not stated in the text read) | Ken to confirm | [Vertex data governance](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/data-governance), DPA read in part |
| **Google Gemini API (AI Studio key)** | Same as above, **only if** `GEMINI_USE_VERTEX` is off | Not applicable if Vertex is live | Paid: prompts and responses logged "for a limited period", no duration stated. Unpaid: not stated | Unpaid tier: **yes** ("improve and develop Google products", humans may read). Paid tier (billing-linked Cloud project): no | [processor terms](https://business.safety.google/processorterms/) for paid use | n/a | [terms](https://aistudio.google.com/docs/terms), effective 2026-03-23 |
| **OpenAI** (embeddings of every indexed chunk and every search query; optional LLM) | **Text of every chunk Genos indexes** (chat, task, note text, AI conversation text) and each search query | Project-level data residency, chosen at project creation and not changeable; embeddings: processing US, Europe (EEA + Switzerland), UAE. Which project region Genos uses: Ken to confirm | API inputs and outputs retained "up to 30 days" for abuse monitoring, then removed. Embeddings: application state none. Zero data retention possible for eligible endpoints (embeddings: yes) **only with OpenAI's prior approval** | **No** by default: "not used to train or improve OpenAI models (unless you explicitly opt in)" | [openai.com/policies/data-processing-addendum](https://openai.com/policies/data-processing-addendum/) (effective 2026-01-01); executed through OpenAI's DPA form, and the text also binds on accepting an order form or using the services | Ken to confirm | [your-data](https://developers.openai.com/api/docs/guides/your-data), [enterprise privacy](https://openai.com/enterprise-privacy/), [data residency](https://developers.openai.com/api/docs/guides/data-residency) |
| **Anthropic** (optional LLM, `CLAUDE_API_KEY`) | Same as Gemini, when a model is routed to it | Not stated on the pages read (the contracting entity is Anthropic Ireland for EEA, Swiss and UK customers, Anthropic PBC otherwise) | Inputs and outputs deleted "within 30 days of receipt or generation" except Files API, a zero-retention agreement, usage-policy enforcement and legal need; flagged content up to 2 years | **No:** "Anthropic may not train models on Customer Content from Services" (Commercial Terms s.B) | [DPA](https://www.anthropic.com/legal/data-processing-addendum) (effective 2025-02-24), incorporated into the Commercial Terms | Through the Commercial Terms if the account exists; Ken to confirm | [retention](https://privacy.claude.com/en/articles/7996866-how-long-do-you-store-my-organization-s-data), [commercial terms](https://www.anthropic.com/legal/commercial-terms) |
| **Tavily** (agent web search) | The model-written search query, verbatim (egress tripwire guards it) | Not stated; the policy says some of its providers are in the United States | "the period necessary to provide and improve the Services", no fixed period | **Not stated for model training.** Policy: "we may use certain portions of your query data to improve our responses to future queries" unless the contract says otherwise | **No DPA found** on the pages read (the privacy policy mentions SCCs with its own providers) | Ken to confirm; probably none | [privacy policy](https://tavily.com/privacy) (updated 2025-11-24), docs landing page only |
| **Stripe** | Account email, username, ids, team email and name, plan, Checkout metadata. Card data never touches Genos | Policy: transfers to the US and India; DPA s.6.1 transfers to Stripe, LLC in the US | No fixed period: "as long as we continue to provide the Services", then as law, fraud and accounting require. Kept after Genos account deletion by decision MIP-874 | **Yes, for its own services:** Stripe says it trains models "to power our Services and protect against fraud". Not our content, but billing identifiers | [stripe.com/legal/dpa](https://stripe.com/legal/dpa), incorporated by reference (the English DPA was not read: the page served the Japanese locale; the privacy policy was read at [stripe.com/en-jp/privacy](https://stripe.com/en-jp/privacy)) | Ken to confirm | privacy policy in English; DPA not read in English |
| **Resend** (email) | Recipient, subject, HTML and text body (message excerpts, task and note titles, sign-up, reset and invite mails, ops alerts), unsubscribe headers | DPA: "primary processing operations take place in the United States"; no region choice stated | Email data kept **30 days** on all plans (content, metadata, logs); deleted within 90 days of account termination; backups not stated | `not stated` | [resend.com/legal/dpa](https://resend.com/legal/dpa), attached to the Terms and binding when the Terms are accepted | Through the Terms; Ken to confirm | DPA in full; [quotas and limits](https://resend.com/docs/knowledge-base/account-quotas-and-limits) |
| **PostHog** (analytics, consent-gated) | After "Accept" only: pageviews (path), identify(user id, team id, role), funnel events; client IP discarded | Frontend host comes from `VITE_POSTHOG_HOST`: which cloud (EU Frankfurt or US) Ken to confirm (Q-REGION). EU Cloud is hosted in Frankfurt | Logs 14 days; AI event prompts and outputs 30 days; backups about 2 weeks (events) and 12 months (app data); data cleared within 30 days of account deletion; event retention depends on plan | `not stated` on the storage page; **DPA text not retrieved** | [posthog.com/dpa](https://posthog.com/dpa): the page exists, but its text was not read | Ken to confirm | [data storage](https://posthog.com/docs/privacy/data-storage) |
| **GIPHY** (GIF search) | Typed search term from our server; users' browsers fetch media directly from GIPHY's CDN (IP, user agent) | `not stated` | `not stated` | `not stated` | **Not read**: GIPHY's support pages returned 403 | Ken to confirm; probably none | none loaded |
| **GitHub** (App and OAuth) | OAuth identity; installation metadata and repository, PR, check and issue data under read-only permissions. No code access | Privacy statement: "your local region, the United States, and other countries" | Account lifetime and contractual need; no fixed period for logs or backups | Controller purposes include "training models" for GitHub's own account data. Not verified for data covered by the DPA | Data Protection Agreement at github.com/customer-terms/github-data-protection-agreement (the DPA text itself was not read) | Ken to confirm | [general privacy statement](https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement) (effective 2026-04-27) |
| **Google OAuth and Calendar** | Sign-in identity; calendar events Genos reads or writes | As Google Cloud above | As Google Cloud above | No for Cloud customer data (see Vertex) | [Cloud DPA](https://cloud.google.com/terms/data-processing-addendum) (whether OAuth sign-in falls under it: Ken or counsel to confirm) | Ken to confirm | see Google rows |
| **Google Cloud Storage** (AI cost dashboards, totals only) | Cost and usage HTML pages; no tenant content, no per-user spend (MIP-1791) | Singapore, per the standing region rule | Bucket lifecycle rule 400 days. DPA: deletion within 180 days after a request | No (processing limited to providing the service) | [Cloud DPA](https://cloud.google.com/terms/data-processing-addendum); whether Cloud Storage is named in its product list was not confirmed | Ken to confirm | DPA read in part |
| **Cloudflare** | DNS records for `genosai.dev` and registrar data. No traffic is proxied | DPA: processing "may" occur outside the EEA, Switzerland and the UK | On termination, deleted or returned at the customer's choice | `not stated` (marketing and advertising use is excluded) | [Cloudflare customer DPA](https://www.cloudflare.com/cloudflare-customer-dpa/) (v6.4, effective 2026-04-03); forms part of the main agreement | Ken to confirm | DPA read in part |
| **Browser push services** (Apple, Google, Mozilla) | Web Push payload, encrypted to the subscribing browser; the service sees endpoint, size, timing | Vendors' own | Vendors' own | n/a | None (no Genos account at these services) | n/a | not read |
| **Customer-chosen webhook URLs** | Event payloads a team owner points at | Customer's choice | Customer's | Customer's | Not a vendor; named as a customer-directed transfer | n/a | n/a |
| ~~**Cohere**~~ | Not used in production (see 2) | n/a | n/a | n/a | n/a | n/a | n/a |
| ~~**WarpStream**~~ | Nothing now | n/a | n/a | n/a | n/a | n/a | n/a |

### The honest answer to "does our data train your AI?"

For the providers that see **customer content** (the LLM and the embedder), the
vendors' own pages say they do **not** train on API data by default: Google on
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

## 2. Production provider variables (names only)

Read on **2026-11-24** with `railway variables --service backend-django --json |
jq keys` (names, never values). Only service `backend-django` was read; other
services were not.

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
| WarpStream | no variable | Nothing in production |

## 3. Questions for Ken (yes/no or one word)

Answer in the task and the register is updated. Linked from MIP-1861.

- **Q-GEMINI.** Is `GEMINI_USE_VERTEX` `true` in production? (Expected yes: no AI Studio key exists.)
- **Q-LLM.** What is `LLM_PROVIDER` in production: `gemini`, `claude` or `openai`? Is any model routed to Anthropic?
- **Q-EMBED.** What is `EMBEDDING_PROVIDER` in production: `openai` or `vertex`? (OpenAI means every chunk goes to a second AI vendor that is not on the privacy page.)
- **Q-REGION.** Which Railway region are Postgres, backend-django and the uploads volume in? Which PostHog cloud (EU or US) is `VITE_POSTHOG_HOST`? Which OpenAI project residency, if any?
- **Q-DPA.** For each vendor in the table: have you accepted its DPA (Railway's DocuSign form, OpenAI's DPA form, the click-through in Google, Stripe, Resend, Anthropic, Cloudflare terms)? Which date? Is there a signed copy outside the repo?
- **Q-ZDR.** Do you want zero data retention at OpenAI (requires their approval) and Anthropic, or is 30 days acceptable?
- **Q-TAVILY.** Tavily offers no DPA on its public pages and may reuse query text. Keep the web-search tool, or ask Tavily for a DPA and no-reuse term first?
- **Q-GIPHY.** Keep the GIF picker (no terms could be read)?

Follow-ups for counsel, not for this page: whether the privacy page must name
OpenAI and GIPHY (it does not today; see THIRD_PARTY_REVIEW section 4, item 5),
and whether Genos's own DPA draft must list these as subprocessors.

## 4. Review rules

- Re-read every vendor page and refresh the "Read" dates **at least once a
  year** and whenever a vendor is added or a provider variable changes.
- A new vendor needs a row here **before** its key goes into Railway (add it to
  `SECRETS_INVENTORY.md` in the same PR).
- When a vendor is removed, strike the row and record the date and what was
  deleted at the vendor.
- Production variables are checked by name only.
