# Data processing addendum — DRAFT FOR COUNSEL (not published)

Status: draft for Ken's lawyer. Not a signed agreement and not on the website. Tracked under
MIP-1251 (genos-docs). The website carries only facts (privacy policy, subprocessor list,
cookies and analytics page, security page); everything below needs commitments only counsel can
make, so it is kept here.

## Facts the site already states (for counsel to check, not to re-draft)

- Hosting: Railway; production runs there. The operator states (2026-11-22) that all cloud resources (Railway services and Postgres, Google Vertex AI, the Google Cloud Storage bucket) are in Southeast Asia (Singapore) for now; this will be updated if that changes.
- Processors and what each receives: `/subprocessors` (source: `genos-frontend/src/lp/privacyProcessors.ts`).
- Deletion: in-app Settings → Account → Delete account; what is not deleted automatically is
  listed in the privacy policy section 4 (processor copies, Stripe record, PostHog data, audit
  records).
- Export: Settings → Account → Export your data (JSON).
- Security measures: `/security` page (TLS, access control; no certifications claimed).
- Cookies and analytics: `/cookies`; analytics only after consent.

## Points that need a decision or a lawyer's wording (not yet written)

1. **Roles.** Which party is the business operator and which the processor for account data and
   for team content. The site says "we process on your behalf" only for the listed processors.
2. **Instructions and purpose limits** for processing customer content (today: `Article 7` of
   the interim Terms: store, back up, search, show, keep safe, fix faults; no training on content).
   Counsel to confirm the no-training sentence can be made as a commitment (it is in the Terms).
3. **Subprocessor changes:** notice period and objection right. The site says it updates the list
   when processors change; no notice period is promised.
4. **Transfers outside Japan:** the site does not yet state the region, but the operator
   has stated it (2026-11-22): all cloud resources are in Southeast Asia (Singapore) for now, to be
   updated if that changes. Counsel to say whether standard contractual clauses or equivalent are
   needed for each processor, given that region.
5. **Security incidents:** notification to customers, timing and content. Not stated on the site.
6. **Audit and information rights:** whether customers may audit, and what Genos provides instead.
7. **Retention and deletion commitments:** the site's facts are in privacy section 4. Counsel to
   decide whether any periods are promised; open items are the retention decision in MIP-1786
   and whether Stripe's records must be kept (MIP-874).
8. **Backups:** schedule and retention are recorded in BACKUP_RESTORE.md §2.0 and §6.
9. **Return and deletion on termination:** Article 11 of the Terms promises an export window on
   service stop; no deletion certificate is offered.
10. **Liability and governing law** for the addendum: counsel.
11. **Reports of content (MIP-3634):** when a team's owner or editors answer a report, they act for the
    customer; when Genos support answers one (`Article 13` of the Terms), it acts on its own behalf, to
    keep the service safe. Counsel to word this in the roles of point 1.

## Open facts for the operator (before counsel can finish)

- PostHog project region (US or EU) and host.
- DPA status with Google, Stripe, Resend, OpenAI and Railway: kept in Genos (MIP-2246).

## Cloudflare as a proxy (since 2026-12-11): facts, draft wording, questions

The public wording below was approved by Ken and counsel on 2026-12-11 and is live on `/privacy` and `/subprocessors`. Tracked in MIP-3087.

### Facts and sources

Pages marked "read 2026-12-11" were read on that day; vendor pages change.

| Fact | Source |
| --- | --- |
| `genosai.dev` and `api.genosai.dev` go through the Cloudflare proxy (free plan). `app.genosai.dev` (real-time) and collab do not | [runbook](../operations/CLOUDFLARE_EDGE_RUNBOOK.md) "Live since 2026-12-11"; `cf-ray` seen on both proxied hosts on 2026-12-11 |
| Cloudflare therefore handles the client IP address and the content of requests and responses on those two hosts, decrypted at its edge | [register](../operations/SUBPROCESSORS.md) Cloudflare row; [EDGE_TLS_POLICY](../operations/EDGE_TLS_POLICY.md) §2 (hosts) and §4 (TLS mode Full: it ends at Cloudflare, then a new TLS connection to the host) |
| Besides passing through, Cloudflare by default stores some file types on its network. On `api.genosai.dev` a cache rule set on 2026-12-11 turns this off; `genosai.dev` (the website and web app files) keeps the default | [privacy policy](https://www.cloudflare.com/privacypolicy/) §6; [default cache behavior](https://developers.cloudflare.com/cache/concepts/default-cache-behavior/); the rule was set by Ken in the dashboard (recorded in Genos, not re-read in the dashboard) |
| Agreement: Cloudflare's Customer DPA, v6.4, effective 2026-04-03; "forms part of the Main Agreement", which includes the Self-Serve Subscription Agreement | [DPA](https://www.cloudflare.com/cloudflare-customer-dpa/), read 2026-12-11 |
| The Self-Serve Subscription Agreement (updated 2025-09-12) §6.1 incorporates the DPA for Customer Content that includes personal data of **European data subjects** (EU, UK, Swiss law) and CCPA "personal information". That clause does not name Japan's APPI | [terms](https://www.cloudflare.com/terms/) §6.1, read 2026-12-11 |
| Roles: Cloudflare is the processor of the customer's personal data (DPA §2.3); its privacy policy says it is also a processor of Customer Logs and a controller for other personal information it collects (§6) | [DPA](https://www.cloudflare.com/cloudflare-customer-dpa/) §2.3; [privacy policy](https://www.cloudflare.com/privacypolicy/) (effective 2025-11-04) §6 |
| Cloudflare keeps rights in "Network Data" it derives from traffic and may use it to provide, maintain, develop and improve its services | [terms](https://www.cloudflare.com/terms/) §2.5, read 2026-12-11 |
| Where: Cloudflare's network, not limited to one country. It says it primarily stores information in the United States and the EEA. Data localization is an Enterprise add-on. Requests from Japan were answered at its Tokyo location on 2026-12-11 | [privacy policy](https://www.cloudflare.com/privacypolicy/) §7; [data localization](https://developers.cloudflare.com/data-localization/); `cf-ray` suffix `NRT` |
| Transfers: EU-U.S. Data Privacy Framework and standard contractual clauses; certified to the Global CBPR and PRP systems | [DPA](https://www.cloudflare.com/cloudflare-customer-dpa/) §3.2, §6; [privacy policy](https://www.cloudflare.com/privacypolicy/) §7 |
| Retention: no period stated for end-user traffic logs. DPA: personal data deleted or returned on termination, at the customer's choice | [privacy policy](https://www.cloudflare.com/privacypolicy/) §11; [DPA](https://www.cloudflare.com/cloudflare-customer-dpa/) §3.1 |
| Cloudflare's own sub-processors: 30 days' notice of a new one, 10 days to object | [DPA](https://www.cloudflare.com/cloudflare-customer-dpa/) §4.4; [list](https://www.cloudflare.com/gdpr/subprocessors/cloudflare-services/) |
| Responses carry `report-to` / `nel` headers, so a browser reports **failed** requests to `a.nel.cloudflare.com` (`success_fraction` 0). Cloudflare says it does not log the client IP in that pipeline | response headers seen 2026-12-11; [Network Error Logging](https://developers.cloudflare.com/network-error-logging/) |
| No cookie was set by the home page or one API path when requested on 2026-12-11. Bot Fight Mode is off | response headers; runbook "Live since 2026-12-11"; [Cloudflare cookies](https://developers.cloudflare.com/fundamentals/reference/policies-compliances/cloudflare-cookies/) |

Not checked: the Cloudflare dashboard (account agreement, log and NEL settings), and cookies
after a rule has challenged or blocked a visitor.

### Subprocessor list: what changes

No row is added or removed on `/subprocessors` or the privacy page: both are built from one
table that already has a Cloudflare row for Turnstile. That row gains the proxy sentences
below. The region column stays "not stated".

### Draft public wording (added after the approved Turnstile sentence, which is unchanged)

> We also use Cloudflare to deliver and protect the Genos web app and API. Requests to the Genos website and API, from your browser, connected apps and integrations, pass through Cloudflare's network, so Cloudflare processes technical information, such as your IP address and browser details, and the content sent and received in those requests (messages, tasks, notes, files and similar).

> また、本サービスのウェブアプリおよび API の配信と保護にも Cloudflare を利用しています。本サービスのウェブサイトおよび API への通信（お使いのブラウザ、連携したアプリケーションおよび外部サービスからのもの）は Cloudflare のネットワークを経由するため、IP アドレスやブラウザの情報などの技術的な情報と、これらの通信で送受信される内容（メッセージ、タスク、ノート、ファイルなど）を Cloudflare が取り扱います。

### Questions for counsel

1. Is the wording enough for the privacy policy, in both languages (Japanese operative)?
2. The self-serve incorporation clause names European and Californian data. Is the DPA enough for
   users in Japan under APPI (entrustment, and transfer to a foreign third party, Article 28), or
   is a further agreement or notice needed?
3. Must the policy name the countries, given a global network?
4. Must Cloudflare's own use of Network Data, or browser error reports to Cloudflare, be stated?
5. The Cookies page names no Cloudflare cookie. Cloudflare's terms (§2.5) allow it to add cookies to the domain, for example after a security challenge. Should the page say so?
6. What should Genos's own DPA say about Cloudflare as a sub-processor (notice and objection)?
