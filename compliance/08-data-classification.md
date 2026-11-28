# 08. Data classification and handling

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: [`../operations/DATA_MAP.md`](../operations/DATA_MAP.md) (every personal-data field,
> enforced by a CI check), the personal-data inventory in the
> findings note of 2026-11-24 on MIP-2200 and the Personal-data minimization
> review of 2026-11-21 (about 55 kinds of data), [`../operations/ASSET_INVENTORY.md`](../operations/ASSET_INVENTORY.md) §3,
> [`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md) §4.

## 1. Rule

Every kind of data has one of four classes. The class decides where it may be
stored, who may read it, what may leave Genos, and how long it is kept.
When unsure, treat it as the higher class.

## 2. Classes

| Class | What | Examples | Handling |
| --- | --- | --- | --- |
| **Secret** | Anything that gives access | `JWT_SECRET_KEY`, `FIELD_ENCRYPTION_KEYS`, vendor keys, OAuth and API-key plaintext, password hashes, recovery codes | Railway variables or the vendor console only. Never in a repo, log, ticket, PR, chat or agent output (names only). Encrypted or hashed at rest. Policy 04 |
| **Restricted** | Customers' content and personal data | Messages, tasks, notes, files, AI history (queries, answers, tool results), email, location, about me, names, IP and user agent, calendar details, invited emails, `stripe_customer_id` | Readable only by the people the ACL allows. Sent to a processor only when the feature needs it and the vendor is in the register (policy 07). Never copied to CI or an agent prompt, and to the owner's device only as an encrypted dump for a named task (policy 03 §6); production is read as counts only. Email, location, about-me, invited and team emails, push keys and two-step secrets are encrypted in the app (policy 04); names, IP and user agent are not; content relies on the host's encryption at rest (policy 04 §2). Retention per policy 09 |
| **Internal** | Operational information about Genos | Runbooks, the threat model, asset and secret inventories (names only), CI settings, cost reports (totals only), the findings notes | In the private docs repo and Genos; not published. The two public repos contain no secrets and no internal-only text |
| **Public** | Meant for anyone | Marketing pages, the public API reference, the privacy policy and terms once approved, open-source code in the public repos | No restriction; published only after review |

## 3. Rules that follow

1. **Inventory first.** A new field, table, log line, analytics event or
   processor flow that holds Restricted data is added to
   [`../operations/DATA_MAP.md`](../operations/DATA_MAP.md) in the same PR (CI
   fails a new model field that is not listed) and gets a retention rule (policy 09).
2. **Minimise.** Do not return, log, index or send a Restricted field unless
   the feature needs it. Examples already applied: logs carry no content or
   email; PostHog is consent-gated, discards IP and carries no team name; cost
   reports hold totals only.
3. **AI use.** What a model sees is a data transfer to a processor: only the
   data the user's own access allows, fenced and labelled as data, never an
   instruction; no content in telemetry.
4. **Labelling.** Documents mark their class in the header when not Internal
   (this folder is Internal). Customer-facing documents are Public only after
   Ken (and counsel, for legal wording) approves.
5. **Transfer.** Restricted data leaves only through the product (export,
   API, webhook by the customer's choice), the processors in the register, or
   Railway backups. A person's own export is by the member themselves and
   raises an alert (policy 05).
6. **Disposal.** Deleted message text is blanked and swept from the index;
   accounts are anonymised on deletion and their media removed. Deleted tasks
   and orphaned files are kept until a manual purge (MIP-2281), and some
   collaborative documents until the sweep is confirmed to delete (policy 09).

## 4. Where Restricted data lives

Postgres (including Yjs documents), the OpenSearch index (text, snippets,
embeddings), the uploads volume, Redis (short-lived embedding cache, 600 s),
the browser (IndexedDB; and, in localStorage for at most 7 days, task
description and note text a save could not store; both wiped at sign-out),
email excerpts through Resend,
embeddings and LLM requests at the processors, Railway backups. This is the
list a deletion or breach assessment walks.

## 5. Known gaps

Customer content is not encrypted by the application (policy 04 §2); uploaded
files are purged only by hand (MIP-2281). Fixed since the first draft: location
data stripped from images (MIP-2234), emails kept out of agent step summaries
(MIP-2253), browser leftovers cleared at sign-out (MIP-2255).
