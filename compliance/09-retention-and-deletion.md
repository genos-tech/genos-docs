# 09. Retention and deletion

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> **Customer-visible retention periods are policy wording: Ken and counsel
> approve the numbers before they appear on the privacy page.** The periods
> in §3 are what runs in production, not a published promise.
> Index: [`README.md`](README.md). Evidence: `retention_purge`,
> `prune_housekeeping`, `purge_deleted_tasks`, `origin/services/account_deletion.py`
> in genos-api; [`../operations/THREAT_MODEL.md`](../operations/THREAT_MODEL.md) §4.1.

## 1. Rule

Keep personal data and content only as long as the person or the product
needs it, or the law requires. When the period ends, delete or anonymise it
by a job that runs, not by hand.

## 2. Deletion on request

- **Account deletion** cancels the person's Stripe subscription first (it stops if
  Stripe cannot be reached), then soft-deletes and anonymises: email, name and profile
  fields are nulled or replaced, avatar and media removed, connected-account
  tokens revoked at the provider, API keys and sessions ended, IP and user
  agent blanked, AI history deleted. The Stripe customer record is kept for
  bookkeeping (decision of 2026-11-02, MIP-874).
- **Closed-team purge** removes a team's content.
- **Content deletion.** A deleted message or task body is blanked; the search
  index is swept every 10 minutes. Yjs documents are not yet purged (MIP-812).
- **Export.** A member can download their own data; each export raises an alert.
- **After a restore** erasures made since the backup are replayed from an
  ids-only log kept 35 days
  ([`../operations/BACKUP_RESTORE.md`](../operations/BACKUP_RESTORE.md)).

## 3. Retention schedule

Ken approved the numbers on 2026-11-24 (decision D5 on MIP-2200). The purge
crons were created and first ran successfully on **2026-11-28** (MIP-2251, where
the period variables set on `retention-purge` are recorded; not re-read since).
An unset period means "keep forever" and the job still succeeds, so the evidence
job should check the values, not only the heartbeat (MIP-2276).

| Data | Period | Mechanism | Running |
| --- | --- | --- | --- |
| Security events (`SecurityEvent`) | 365 days; high-volume rows 90 | `security-event-prune`, `retention-purge` | yes |
| IP and user agent on security events | Blanked after 90 days | `retention-purge` | yes |
| AI runs / agent step output / agent sessions | 180 / 30 / 180 days (answer source ids kept with the run) | `retention-purge` | yes |
| Email notification events | 90 days | `retention-purge` | yes |
| Webhook delivery payloads | 30 days | `retention-purge` | yes |
| Note versions | 90 days | `retention-purge` | yes |
| Task activity history | 365 days; old bodies blanked at 30 | `retention-purge` | yes |
| Expired tokens, invites, verification, push subscriptions | Expiry plus a margin | `housekeeping-prune` | yes |
| Deletion tombstones; member activity rows | Per the job | `tombstone-prune`, `member-memory-sweep` | yes |
| Closed teams; demo accounts | Per the job | `closed-team-purge`, `demo-user-cleanup` | scheduled |
| Orphaned collaborative documents | Idle 30 days | `collab-orphan-sweep` | scheduled; whether it deletes or only reports is not confirmed |
| Tasks with status Deleted; orphaned and detached files | After a grace period | `file-purge` cron, which has `backend-django` run the purge commands (`operations/FILE_PURGE.md`) | no: built, switched off (MIP-2281) |
| Messages, tasks, notes, files | While the account or team exists | product content | n/a |
| Deleted accounts | Anonymised at once; billing record kept at Stripe | account deletion | yes |
| Backups | Up to 27 days (Railway), then gone | policy 10 | yes |
| Logs | Railway's retention (`TBD (operator)`); no content in them | provider | n/a |

## 4. Rules

1. Every new table or log with Restricted data ships with a retention rule
   and a job in the same change (policy 08).
2. A purge job is a cron service with a heartbeat, so a missed run alerts
   (policy 05). It was dry-run before its first real run. The scheduled jobs delete (`--apply`);
   a run by hand is a dry run that reports counts, unless Ken says to apply.
3. Legal hold: if counsel or an authority requires data to be kept, Ken records
   the hold on a task and the affected job skips it.
4. Retention figures that customers will read are approved by Ken and counsel
   before they are published.

## 5. Known gaps

Deleted tasks and orphaned files are not purged on a schedule yet: the schedule
is built and switched off (MIP-2281, `operations/FILE_PURGE.md`); the
collaborative-document sweep's live mode is unconfirmed; the privacy page does
not state every period the code has ([MIP-2689](https://app.genosai.dev/workspace/tasks/project/1/task/3899)).
