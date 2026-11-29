# 07. Vendor management

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: [`../operations/THIRD_PARTY_REVIEW.md`](../operations/THIRD_PARTY_REVIEW.md),
> [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §5,
> [`../legal/DATA_PROCESSING_ADDENDUM_DRAFT.md`](../legal/DATA_PROCESSING_ADDENDUM_DRAFT.md).

## 1. Rule

A vendor receives customer or personal data, or can reach production, only
after the owner has recorded what it receives, why Genos needs it, and what
its security and data terms say. Prefer fewer vendors and less data per
vendor.

## 2. Register

[`../operations/SUBPROCESSORS.md`](../operations/SUBPROCESSORS.md) is the vendor
register: per vendor, what Genos sends, region, retention, training terms, DPA
status and owner. [`../operations/THIRD_PARTY_REVIEW.md`](../operations/THIRD_PARTY_REVIEW.md)
holds the code-level data flows, and
[`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §5 the
logins. Vendors that receive data: Railway (hosting, everything, in
Singapore), Google (Vertex AI on its global endpoint, with no data residency,
for the LLM and the search embeddings, as read on 2026-11-29; sign-in,
Calendar, cost-report storage), Tavily, Stripe, Resend, PostHog (consent-gated,
US cloud), GIPHY, GitHub, Have I Been Pwned (hash prefix only), Cloudflare (DNS, and Turnstile on the
password forms),
browser push services. Anthropic and OpenAI keys are set but get no customer
content once the API refuses a member's Claude or GPT choice (register
section 2); `EMBEDDING_PROVIDER` and `LLM_PROVIDER` decide that, and the code
default of the first is `openai`. A customer's webhook URL or connected AI app is the
customer's choice, not a vendor.

## 3. Before adding or keeping a vendor

1. Need: what feature breaks without it, and is there a vendor already
   approved that can do it?
2. Data: what exactly is sent, by which code path; can it be less (totals
   instead of rows, a hash instead of text)?
3. Terms: training and retention on our data, sub-processors, location
   (Singapore region preferred for cloud resources), breach notice duty, a
   signed DPA where personal data is processed. Record the page read and the
   date, and whether the DPA is accepted.
4. Access: console MFA, spend cap, the smallest API-key scope, an expiry.
5. Exit: how to delete our data and revoke access.
6. Customer-facing: add it to the privacy policy's processor list (counsel
   approves wording).
7. Cost: every paid AI call spends customer credits; the credit engine and
   kill switches stay in front of it.

## 4. Monitoring

Once a year, and when a vendor reports an incident, Ken re-reads the register:
still needed? new data sent? terms changed? MFA and spend cap still set? Vendor
security emails are read the same day. A vendor incident that touches our data
follows policy 12. Reviews are recorded as a dated task comment.

## 5. Cloud hosting

Railway hosts production. Its security statements, sub-processors and
the 2026-10-21 disclosure are reviewed in THIRD_PARTY_REVIEW §2.1. Only
Railway members can read variables, so the member list is controlled
(policy 02). Backups stay inside Railway (policy 10).

## 6. Known gaps

- Whether each vendor's DPA is accepted, and on what date, is not recorded
  (MIP-2246, question Q-DPA; Ken to confirm).
- Whether the coding-agent accounts are set to no training (Q-DEVAI): Ken to
  confirm.
- Console MFA and spend caps unrecorded (MIP-771).
- Tavily and GIPHY: no DPA found.
- Unneeded accounts: WarpStream (close after the leaked keys are revoked,
  MIP-733), the paused GCP resources.
