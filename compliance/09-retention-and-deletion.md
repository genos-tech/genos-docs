# 09. Retention and deletion

> **DRAFT, not approved** (MIP-2274). Owner: Ken. Next review: 2027-11-24.
> **Customer-visible retention periods are policy wording: Ken and counsel
> approve the numbers before they appear on the privacy page.** The periods
> in §3 are the owner's working rules and the code defaults, not a published promise.
> Index: [`README.md`](README.md). Evidence: `retention_purge`,
> `prune_housekeeping`, `purge_deleted_tasks`, `origin/services/account_deletion.py`
> in genos-api; [`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md) §4.1.

## 1. Rule

Keep personal data and content only as long as the person or the product
needs it, or the law requires. When the period ends, delete or anonymise it
by a job that runs, not by hand.

## 2. Deletion on request

- **Account deletion** soft-deletes then anonymises: email, name and profile
  fields are nulled or replaced, avatar and media removed, connected-account
  tokens revoked at the provider, API keys and sessions ended, IP and user
  agent blanked, AI history deleted. Billing identity stays at Stripe for
  bookkeeping (decision of 2026-11-02, MIP-874); the subscription is to be
  cancelled at deletion (gap, MIP-2254).
- **Closed-team purge** removes a team's content.
- **Content deletion.** A deleted message or task body is blanked; the search
  index is swept every 10 minutes. Yjs documents are not yet purged (MIP-812).
- **Export.** A member can download their own data; each export raises an alert.
- **After a restore** erasures made since the backup must be replayed
  (gap, MIP-2249).

## 3. Retention schedule

"Running" means the cron is scheduled in production. Today **none of the purge
crons is declared in the Railway IaC**, so every period below that depends on
one is, in practice, "forever" until MIP-2251 schedules them. The owner confirms
live state before this policy is approved.

| Data | Period | Mechanism | Running |
| --- | --- | --- | --- |
| Security events (`SecurityEvent`) | 365 days (minimum 90) | `SECURITY_EVENT_RETENTION_DAYS` | via the purge job |
| IP and user agent on security events | Blank after 90 days (proposed) | MIP-2252 | no |
| AI runs, steps, summaries | 180 days for runs; tool output 30 days (proposed) | `retention_purge` | no |
| Agent memory events and item-days | 180 / 365 days | pruned when a member writes; daily sweep proposed | partly |
| Email notification events | 90 days (approved by Ken) | `retention_purge` | no |
| Webhook delivery payloads | 30 days (proposed) | MIP-2252 | no |
| Housekeeping rows (expired tokens, invites, verification) | Expiry plus a short margin | `prune_housekeeping` | no |
| Tasks with status Deleted | Purged after the grace period | `purge_deleted_tasks` | no |
| Task activity history | 365 days; old bodies blanked at 30 days (proposed) | MIP-2252 | no |
| Note versions | Cap or 90 days (proposed) | MIP-2252 | no |
| Messages, tasks, notes, files | While the account or team exists | product content | n/a |
| Deleted accounts | Anonymised at once; billing id kept for bookkeeping, redacted after the bookkeeping period | MIP-2252 | partly |
| Backups | Up to 27 days (Railway), then gone | policy 10 | yes |
| Logs | Railway's retention (`TBD (operator)`); no content in them | provider | n/a |

## 4. Rules

1. Every new table or log with Restricted data ships with a retention rule
   and a job in the same change (policy 08).
2. A purge job is a cron service with a heartbeat, so a missed run alerts
   (policy 05). It is dry-run first, and a production run is counts only.
3. Legal hold: if counsel or an authority requires data to be kept, Ken records
   the hold on a task and the affected job skips it.
4. Retention figures that customers will read are approved by Ken and counsel
   before they are published.

## 5. Known gaps

Purge crons not in the IaC (MIP-2251); shorter periods not yet implemented
(MIP-2252); Stripe subscription after deletion (MIP-2254); Yjs documents
(MIP-812); erasures after a restore (MIP-2249); agent session summary has no
policy (MIP-2255).
