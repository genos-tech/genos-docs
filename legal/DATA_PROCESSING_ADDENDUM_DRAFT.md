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
8. **Backups:** schedule and retention are not documented (BACKUP_RESTORE.md has blank cells).
9. **Return and deletion on termination:** Article 11 of the Terms promises an export window on
   service stop; no deletion certificate is offered.
10. **Liability and governing law** for the addendum: counsel.

## Open facts for the operator (before counsel can finish)

- PostHog project region (US or EU) and host.
- Whether any DPA has been accepted with Google, Stripe, Resend, OpenAI or Railway (THIRD_PARTY_REVIEW
  §2–3 records `TBD` for each).
