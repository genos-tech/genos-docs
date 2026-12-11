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
| Postgres (all customer data, Yjs documents) | Railway volume backups: daily (added 2026-11-23) and weekly (set 2026-11-22). Weekly kept 27 days | Worst-case loss is about one day. Railway backups restore only into the same project and environment. Wiping a volume deletes its backups |
| Uploads volume (files, avatars) | Railway volume backups: daily and weekly (confirmed in the dashboard 2026-12-06) | Worst-case loss is about one day. Wiping a volume deletes its backups |
| OpenSearch | Not backed up: rebuilt from Postgres by the reindexer | Recovery means a reindex |
| Redis | Not backed up: cache and rate-limit state only | |
| Source and docs | Git remotes (GitHub) and local clones | |
| Secrets | Railway variables                       | Recovery copy: open item, tracked in Genos (policy 04 §6) |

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
| Recovery point (data loss) | 24 hours for Postgres and uploads | daily and weekly schedules |
| Recovery time | Proposed: 4 hours for the database               | A restore drill was timed and passed on 2026-12-11 ([BACKUP_RESTORE](../operations/BACKUP_RESTORE.md) §6); rehearsal on a dev copy 2026-10-19 (MIP-2248) |

## 5. Testing

A restore drill every quarter into a scratch copy, never over production
(BACKUP_RESTORE §9 and RESTORE_DRILL_CHECKLIST): restore a fresh dump and an
uploads copy, verify, record sizes, RTO, RPO and result, and delete the copy.
The first drill ran on 2026-12-11 and passed (MIP-2248); next due
**2027-02-22**. Railway restores its own backups only into the same project and
environment. A dump restore was
rehearsed on 2026-10-19.

## 6. Protection of backups

Backups are Railway's, readable by Railway project members and covered by the
member control in policy 02. Railway's encryption of backups at rest is
stated in Railway's documentation as AES-256 (read 2026-11-24). A dump taken for a
purpose is stored encrypted, kept for the task only and deleted after it.

## 7. Known gaps

Open items are tracked in Genos (MIP-773, MIP-2280, MIP-2284). The first timed
restore drill passed on 2026-12-11 (MIP-2248).
