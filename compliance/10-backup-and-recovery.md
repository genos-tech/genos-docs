# 10. Backup and recovery

> **DRAFT, not approved** (MIP-2274, updated 2026-11-29). Owner: Ken. Next review: 2027-11-24.
> Index: [`README.md`](README.md). Evidence: [`../operations/BACKUP_RESTORE.md`](../operations/BACKUP_RESTORE.md)
> (the how-to, in full), [`../operations/ROLLBACK.md`](../operations/ROLLBACK.md).

## 1. Rule

Every data store that cannot be rebuilt is backed up, the backup is kept apart
from the thing it protects, and a restore is proven on a schedule, because a
backup nobody has restored is a hope.

## 2. What is backed up

| Store | Backup | Notes |
| --- | --- | --- |
| Postgres (all customer data, Yjs documents) | Railway volume backups: daily (added 2026-11-23) and weekly (set 2026-11-22). Weekly kept 27 days | Worst-case loss is about one day. Backups stay inside Railway and restore only into the same project and environment. Wiping a volume deletes its backups |
| Uploads volume (files, avatars) | Weekly schedule reported 2026-11-22 after an earlier check that day found none; **unconfirmed** | Up to 7 days of uploads if the schedule exists; otherwise everything since the last manual copy |
| OpenSearch | Not backed up: rebuilt from Postgres by the reindexer | Recovery means a reindex |
| Redis | Not backed up: cache and rate-limit state only | |
| Source and docs | Git remotes (GitHub) and local clones | |
| Secrets | Railway variables; **no escrowed copy** | Gap, policy 04 §6 |

A manual dump to a separate location is taken before any risky operation
(migration of large tables, a volume change, a database password rotation),
using the procedure in BACKUP_RESTORE §2.2.

## 3. Restore

Who: Ken (workspace owner). How: BACKUP_RESTORE §2.5 (from a Railway backup)
and §2.3 (from a dump), media §3. Replacing production's data with a backup
is §2.6 and needs Ken's explicit decision. Verification after a restore: the
row-count comparison, the `yjs_documents` hash, the API boots, a task, a note
and a chat open (§2.4). After a restore of data older than a deletion, replay
the erasures (BACKUP_RESTORE, `replay_erasures`).

## 4. Targets

| Measure | Target today | Basis |
| --- | --- | --- |
| Recovery point (data loss) | 24 hours for Postgres; 7 days for uploads, unconfirmed | daily and weekly schedules |
| Recovery time | Not measured. Proposed: 4 hours for the database | The 2026-10-19 rehearsal ran on a dev copy; no timed restore from a Railway backup yet (MIP-2248) |

## 5. Testing

A restore drill every quarter into a scratch copy, never over production
(BACKUP_RESTORE §9 and RESTORE_DRILL_CHECKLIST): restore a fresh dump and an
uploads copy, verify, record sizes, RTO, RPO and result, and delete the copy.
Next drill due **2027-02-22**; the first is still open (MIP-2248). Railway
restores its own backups only into the same project and environment, so the
drill checks that they exist but does not restore them. A dump restore was
rehearsed on 2026-10-19.

## 6. Protection of backups

Backups are Railway's, readable by Railway project members and covered by the
member control in policy 02. Railway's encryption of backups at rest is
stated in Railway's documentation as AES-256 (read 2026-11-24); its audit report
has not been read. A dump taken for a
purpose is stored encrypted, kept for the task only and deleted after it.

## 7. Known gaps

No copy outside Railway and no key escrow (MIP-773, Blocked); no timed restore
from a Railway backup (MIP-2248); Railway's SOC 2 report not read; no backup
operator (MIP-2280). whether the uploads volume has a backup schedule is
unconfirmed: Ken to confirm in the dashboard (MIP-756).
