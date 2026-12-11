# Backups, restore, and data-store exposure (Railway)

What has to be backed up, how to restore it, and what has been tested. It
also covers which data stores are reachable from the internet and how to
rotate their passwords without downtime. Production runs only on Railway
([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md)).

**Railway backups (updated 2026-11-23, MIP-1976):** the workspace is on the Pro plan,
`postgres-volume` is 5,000 MB (database about 165 MB on 2026-11-23). The Postgres volume has
**daily and weekly backups** (daily added by Ken on 2026-11-23). Retention follows Railway's
schedule; the privacy page states the outer bound ("up to 27 days"), which daily backups do not
change. A test restore of a Railway backup by the workspace owner is still open (§9).

**Uploads volume backups: daily and weekly.** Ken confirmed both on `backend-django-volume`
in the Railway dashboard on 2026-12-06. `.railway/railway.ts` does not declare volume backups, so
the dashboard is where to check them. A test restore of a Railway backup is still open (§9).

**Tested:** the Postgres and media restores below were rehearsed on
2026-10-19 against a copy of the dev database (MIP-620), using the same
commands written here. Every table's row count and every sequence matched
after the restore, the `yjs_documents` bytes were identical, and the api
booted, migrated and served reads from the restored copy. **Not tested:**
anything on Railway itself. Railway's backup feature, its retention and its
encryption are dashboard facts. They're in the checklist (§6) for whoever
has dashboard access to confirm and record.

## 1. What holds data, and what a loss costs

| Store | Holds | Back it up? | If it's lost |
| --- | --- | --- | --- |
| **Postgres** (`Postgres` plugin, volume `postgres-volume`) | Everything durable: users, teams, chat, tasks, notes, billing state, API keys (hashed), OAuth tokens (encrypted), **and every collaborative document** (`yjs_documents`, the table genos-collab writes; MIP-620 checked it's in the dump) | **Yes.** Railway volume backups, daily and weekly (§2.0), plus a dump you take yourself (§2.2) | Everything |
| **Media volume** (backend-django, `backend-django-volume`, at `DJANGO_MEDIA_ROOT`) | Every upload: avatars, chat attachments and inline images, task and note attachments, custom emoji | **Yes.** Railway volume backups, daily and weekly, plus a copy you take yourself (§3.1). A Postgres backup doesn't contain it | The files. Rows still point at them, so they 404 |
| **Redis** (`Redis` plugin) | Read caches (≤ 1 h), throttle counters (2 days), presence | No: a cache, rebuilds itself | Cold reads for a few minutes. Sign-in is refused while Redis is *down* (MIP-724), not after it comes back empty |
| **OpenSearch** (`opensearch` service) | The search index, derived from Postgres | No | Search, until `opensearch_reindex` rebuilds it ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §7). Its volume and certificates are covered in §4.4 there |

Postgres and the media volume are two separate backups taken at two
separate times. After restoring either one, run `media_check` (§4) to find
rows whose file isn't in the volume.

## 2. Postgres

### 2.0 Railway's own backup (what runs without anyone doing anything)

Railway backs up **volumes**, and the Postgres plugin's data lives on
`postgres-volume`, so a volume backup covers the whole database. Source:
[Railway: Volume backups](https://docs.railway.com/volumes/backups), read
2026-11-22.

- **Schedules on:** daily and weekly, on `postgres-volume` and on
  `backend-django-volume`. Railway keeps a daily backup (every 24 h) for 6 days
  and a weekly one for **27 days**. There is also a monthly schedule (every 30
  days, kept 89 days), not selected.
- **Worst-case loss:** about a day of writes, and the oldest restore point
  is about 27 days back. Take a dump (§2.2) before a risky change.
- **Billing:** backups are incremental and copy-on-write, charged per GB per
  minute at the same rate as volumes, on the data exclusive to a backup only.
- **Limits and caveats from Railway's page:** the feature is described as
  still under development; manual backups are limited to 50% of the volume
  size; **wiping a volume deletes all its backups**; a backup can only be
  restored into the **same project and environment**. The page says nothing
  on encryption at rest, point-in-time recovery or database consistency of a
  backup taken while the database runs (§6).
- **Not a substitute for a dump** when a copy must live outside Railway or
  must be restorable into another project: a backup stays inside Railway.

### 2.1 Version rule: restore into the same major version or newer

`pg_restore` can't load a dump made by a **newer** `pg_dump` into an older
server. The 18 client writes `SET transaction_timeout`, which a 15 server
rejects (`unrecognized configuration parameter "transaction_timeout"`).
Check the production server's version first, and use a client of that same
major version:

```bash
# The api image has no psql, so ask Django.
railway ssh --service backend-django \
  "python manage.py shell -c \"from django.db import connection as c; print(c.pg_version)\""
# 180006 = 18.6. The first two digits are the major version.
```

**Record the answer in §6.** (The `POSTGRES_18` in
`genos-platform/infra/gcp/variables.tf` was GCP's Cloud SQL, not Railway.)

### 2.2 Take a dump

From a laptop with a Postgres client of that major version, over the
**public TCP proxy**. This is the only way a laptop can reach Railway's
Postgres. `DATABASE_URL` uses `postgres.railway.internal`, which only
resolves inside Railway, so `railway run` can't reach it.

```bash
# The dashboard's Postgres → Connect → "Public network" URL. Railway's
# TCP proxy offers TLS; require it.
export SRC='postgresql://…@….proxy.rlwy.net:NNNNN/railway?sslmode=require'

pg_dump "$SRC" -Fc --no-owner --no-privileges -f genos-$(date -u +%Y%m%dT%H%MZ).dump
pg_restore --list genos-*.dump | grep -c 'TABLE DATA'   # > 0, about 100 today
```

`-Fc` is the custom format: compressed, and `pg_restore` can restore one
table from it. `--no-owner --no-privileges` makes the dump restorable into
a database whose role names differ (a new Railway project, a laptop).

With the TCP proxy off (§5 recommends that), dump from inside the private
network instead. A temporary service with the Postgres image works (`railway
ssh` into it, `pg_dump "$DATABASE_URL"`, then copy the file out). So does
turning the proxy on for the length of the dump and off again afterwards.

A dump is a full copy of every tenant's data, including every collaborative
document. OAuth tokens and, since MIP-619, users' emails and profile PII are
in it encrypted under `FIELD_ENCRYPTION_KEYS`, and emails are found through
hashes under `BLIND_INDEX_KEYS`. A restore is unreadable without the first
ring, and nobody can sign in without the second, so keep both with the
backup's records, never inside the dump. The rest of the dump is plaintext:
encrypt it at rest (an encrypted disk, or `age`/`gpg` before it leaves the
machine). Delete local copies when the drill or migration is done.

### 2.3 Restore

Into an **empty** database on a server of the same major version or newer:

```bash
export DST='postgresql://…/railway?sslmode=require'

pg_restore -d "$DST" --no-owner --no-privileges --exit-on-error genos-….dump
```

`--exit-on-error` stops on the first failure instead of finishing with
half the tables. A restore into a new database needs nothing else: the
dump creates every table, index, sequence and the `yjs_documents` table.

**Pointing the api at it:** the api refuses a Postgres connection without
TLS outside `DEBUG` (MIP-621). Railway's Postgres offers TLS, so a
`${{Postgres.DATABASE_URL}}` reference just works. A restore *target* you
create yourself (a plain `postgres` container) has to offer TLS too, or the
api won't boot against it. That's intended. For a local drill only, run the
api with `DJANGO_DEBUG=true` and `?sslmode=disable`.

On Railway, `migrate` runs in `backend-django`'s pre-deploy step
([RAILWAY_DEPLOY.md](RAILWAY_DEPLOY.md) §6), so a dump from an older release
gains the newer migrations at the first deploy against it. That's expected.
The api image's own start command does not migrate: for a restore target
outside that pipeline, run `python manage.py migrate` yourself.

### 2.4 Verify a restore

Run this against the source and the restored copy, then `diff` the two
outputs. It prints every table's exact row count and every sequence's
current value (a sequence that restored behind its table would hand out
duplicate ids):

```sql
-- counts.sql
select 'rows', table_name,
       (xpath('/row/c/text()',
              query_to_xml(format('select count(*) as c from public.%I', table_name),
                           false, true, '')))[1]::text::bigint
  from information_schema.tables
 where table_schema = 'public' and table_type = 'BASE TABLE'
union all
select 'seq', sequencename, coalesce(last_value, 0)
  from pg_sequences
 where schemaname = 'public'
order by 1, 2;
```

```bash
psql "$SRC" -At -F' ' -f counts.sql > src.txt
psql "$DST" -At -F' ' -f counts.sql > dst.txt
diff src.txt dst.txt && echo "every row count and sequence matches"
```

The source has to be quiet for an exact match (a dump of a live database is
a consistent snapshot, but rows written after it won't be in it). Against a
live source, expect small differences on the busy tables only.

Collaborative documents are binary, so check their bytes, not only their
count:

```sql
select md5(string_agg(document_name || ':' || md5(data), ',' order by document_name))
  from yjs_documents;
```

Then boot the api against the copy and open a task, a note and a chat.

### 2.5 Restore from a Railway backup (who: the workspace owner)

Only someone who can open the project's Postgres service settings can do
this: the **workspace owner** (the dashboard's role rules for other members
are not documented on Railway's page; assume owner only). Steps, from
Railway's page:

1. Postgres service → **Backups** tab → find the backup by its date stamp →
   **Restore** (takes seconds to minutes depending on size).
2. The change is **staged, not applied**: open **Details** at the top of the
   project canvas. A new volume named after the backup's date stamp is
   mounted at the original's path. The old volume stays, unmounted, under
   its own name.
3. The staged data cannot be queried before you deploy, so check the backup's
   date stamp and size here, and verify the data right after (§2.4). There is
   no documented way to open a backup of production's volume in a separate
   instance: for a drill, use [`RESTORE_DRILL_CHECKLIST.md`](RESTORE_DRILL_CHECKLIST.md).
4. **Deploy** applies it and redeploys the service. The old volume is kept
   (and keeps the newer backups), so the swap can be undone by remounting it.
   Delete it only when the restore is proven and the retention need is gone.
5. Follow §2.6 steps 1, 3 and 4 (pause writers, clear caches, `media_check`,
   `opensearch_reindex`): a restore fires no Django signals and the search
   index still holds rows the restore removed.

Never restore over production as a test. A restore replaces every write since
the backup.

### 2.6 Replacing production's data with a backup

This is the last resort: every write since the dump is lost. If it's needed:

0. **Before touching anything**, while the live database is still the
   current one, export the erasure log (MIP-2249). It lists object types,
   ids and times only, no personal data, and it lives in the database the
   restore replaces, so it must be saved first:
   ```bash
   railway ssh --service backend-django \
     "python manage.py replay_erasures --export /tmp/erasures.json"
   ```
   Copy the file off the container. Note the backup's time (the restore
   point), which is the `--since` value in step 5.
1. Stop writes first: pause backend-django, backend-flask, backend-collab
   and every cron service. A collab server still holding an open document
   writes its in-memory copy back over the restored row.
2. Restore (§2.3) into a **new** database and verify it (§2.4), then swap
   `DATABASE_URL` and collab's `PG_*` over to it. Restoring in place over
   the old database leaves no fallback.
3. Clear the read caches. Membership caches are invalidated by Django
   signals, which a restore doesn't fire. Without this, a removed member
   keeps access for up to 5 minutes:
   ```bash
   railway ssh --service backend-django \
     "python manage.py shell -c \"from django.core.cache import cache; cache.delete_pattern('*')\""
   ```
   This deletes every `origin:` key. That includes the throttle counters,
   because both caches share that prefix (tested). Losing them is harmless:
   it resets rate-limit windows and `throttle_denials` history. Keys outside
   the prefix are left alone, which is why this is safer than `FLUSHALL`.
4. Redeploy the services, then run `media_check` (§4) and
   `opensearch_reindex` ([`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §7). The
   index still holds documents the restore removed.
5. **Replay the erasures** (MIP-2249). The restore brought back accounts,
   teams, tasks and messages that people erased after the backup; they must
   stay erased. Put the exported file on the service, dry run first (counts
   only), then apply:
   ```bash
   python manage.py replay_erasures --from-file erasures.json --since <backup time, ISO>
   python manage.py replay_erasures --from-file erasures.json --since <backup time, ISO> --apply
   ```
   It re-runs the same deletion services (account deletion, team purge,
   deleted-task purge, message tombstone), accounts first. It is idempotent:
   a second run reports everything as `gone`. An account that owns a team
   with other members is reported as `skipped`, not deleted: transfer
   ownership, then run it again. Then redo the search reindex of step 4, so
   the replayed deletions leave the index. The log rows are pruned after 35
   days by `prune_housekeeping` (set `erasure_events`).

## 3. Media volume

### 3.1 Back it up

Railway volumes have their own backups (service → **Backups** tab, §2.0 and
§2.5 have the mechanics). `backend-django-volume` has daily and weekly
schedules (confirmed in the dashboard 2026-12-06). To take a copy you hold
yourself:

```bash
# Single quotes: $DJANGO_MEDIA_ROOT expands on the service, not your laptop
# (RAILWAY_DEPLOY §8; unset means /app/uploads).
railway ssh --service backend-django \
  'cd "${DJANGO_MEDIA_ROOT:-/app/uploads}" && tar -czf - . | base64' \
  | tr -d '\r' | base64 -d > media-$(date -u +%Y%m%dT%H%MZ).tgz

# A checksum per file, taken on the server, to verify the copy against.
railway ssh --service backend-django \
  'cd "${DJANGO_MEDIA_ROOT:-/app/uploads}" && find . -type f -print0 | sort -z | xargs -0 sha256sum' \
  | tr -d '\r' > media.sha256
```

The `base64` round trip keeps the binary intact through the CLI's terminal
stream, and `tr -d '\r'` drops any carriage returns a terminal adds. The
same round trip through a container shell gave a byte-identical Postgres
dump in the drill. Check the result anyway:

```bash
mkdir media-check && tar -xzf media-*.tgz -C media-check
(cd media-check && sha256sum --quiet -c ../media.sha256) && echo "every file matches"
```

### 3.2 Restore

To a new volume, or back into the existing one, with the service paused:

```bash
# Upload in base64, decode on the service, then verify there.
base64 < media-….tgz | railway ssh --service backend-django \
  'base64 -d | tar -xzf - -C "${DJANGO_MEDIA_ROOT:-/app/uploads}"'
railway ssh --service backend-django \
  'cd "${DJANGO_MEDIA_ROOT:-/app/uploads}" && sha256sum --quiet -c -' < media.sha256 \
  && echo "every file matches"
```

If `railway ssh` doesn't pass stdin through on your CLI version, restore
through the dashboard's volume backup instead. Then run `media_check` (§4).

**Tested:** both pipelines above, run exactly as written on the dev uploads
tree (621 files), with `docker exec -i` standing in for `railway ssh`. Every
checksum matched, both after downloading and after uploading into an empty
directory. Not tested: `railway ssh` itself against Railway.

## 4. `media_check`: rows whose file is missing

```bash
railway ssh --service backend-django "python manage.py media_check"
railway ssh --service backend-django "python manage.py media_check --list"   # every missing path
```

This reads every `FileField` on every model and checks storage for each
non-empty value. It prints a count per field and exits 1 if anything is
missing. Inline chat images (`chats/<id>/inline/`) aren't checked: no row
names them, only a URL inside a message body. They rely on the volume
backup alone.

Run it after any Postgres or media restore. A missing file can't be
recovered from the database. If the volume backup doesn't have it, the
owner re-uploads.

## 5. Exposure: what is reachable from the internet

| Store | Reachable from the internet? | How to check | Recommendation |
| --- | --- | --- | --- |
| Postgres | Only if its **TCP proxy** is on | `railway variables --service Postgres` lists `RAILWAY_TCP_PROXY_DOMAIN` and `DATABASE_PUBLIC_URL` while it's on. Or the dashboard: Postgres → Settings → Networking | **Off.** Turn it on for a dump or a migration only, then off again |
| Redis | Only if its TCP proxy is on | Same, `REDIS_PUBLIC_URL` | **Off.** The api already refuses a public Redis URL (MIP-621); nothing needs it |
| OpenSearch | No public domain | [`RAILWAY_DEPLOY.md`](RAILWAY_DEPLOY.md) §4.4: the node refuses to boot with one | Already enforced |
| Media | Through the api only: `/media/…` checks the requester's access per file, except the public avatar and emoji prefixes | `origin/views/common/media_views.py` | Already enforced |

What turning a proxy off breaks: only the laptop commands that use it. Those
are `railway connect Postgres`, `railway connect Redis`, the laptop
`pg_dump` in §2.2, and any external tool you've pointed at the public URL.
Every service reaches Postgres and Redis over the private network
(`*.railway.internal`), so none of them notice. Check the variable list of
each service for a `DATABASE_PUBLIC_URL` or `REDIS_PUBLIC_URL` before you
turn a proxy off. Either one means something was pointed at the proxy and
has to move to the private reference first.

When a proxy is on, the password is the only thing protecting the database.
Rotate it (§7) after any period the proxy was on and the URL was shared.

## 6. Dashboard checklist (confirm and record here)

These can't be read from the code. Someone with Railway dashboard access
confirms each one and fills in the answer and the date.

| Check | Where | Answer | Date |
| --- | --- | --- | --- |
| Postgres major version | §2.1 command | Not yet recorded (the 2026-11-22 run had no linked Railway project) | |
| Postgres backups: on? schedule? retention? | Postgres → Backups | **On; daily added 2026-11-23 (MIP-1976). At this check: weekly, kept 27 days** (Pro plan; `postgres-volume` 5,000 MB, 311 MB used) | 2026-11-22 |
| Media volume backups: on? schedule? retention? | backend-django → Backups | **On: daily and weekly** (confirmed by Ken). Retention per Railway's schedules (§2.0) | 2026-12-06 |
| Test restore of a Railway backup (§9) | Postgres → Backups → Restore | Open: not done yet | |
| OpenSearch volume (if attached) | opensearch → Volume | Not needed, rebuildable | |
| Encryption at rest for databases and volumes | Railway's security docs, or their support | Railway security docs, read 2026-11-24: "All data stored on Railway is encrypted at rest with AES-256 in every region" (volumes, backups, PITR archives). Vendor statement, not audited; SOC 2 request drafted in [`RAILWAY_ATTESTATION_REQUEST.md`](RAILWAY_ATTESTATION_REQUEST.md) | |
| Postgres TCP proxy | §5 | Should be off | **Off.** Deleted 2026-11-01 (MIP-756); `railway tcp-proxy list` is empty |
| Redis TCP proxy | §5 | Should be off | **Off.** Deleted 2026-11-01 (MIP-756) |
| Who can open the dashboard (every member can read every variable) | Project → Members | Open | |
| Leftover GCS bucket `<project>-media` from the destroyed GCP stack | §8 | Should be deleted | |

**Restore drill results** (RTO and RPO, MIP-2248). How each figure is
measured: [`RESTORE_DRILL_CHECKLIST.md`](RESTORE_DRILL_CHECKLIST.md) §5.

| Date | Database / dump / uploads size | RTO (restore to verified) | RPO Postgres / uploads (newest Railway backup's age) | Copy taken / deleted | Result |
| --- | --- | --- | --- | --- | --- |
| 2026-12-11 | 264 MB restored / 50.5 MB dump / 116.5 MB uploads (1,858 files) | 1 min 44 s (data only: no new services, variables, domains or reindex) | 3 h / 13 h | 08:28:15Z / 08:30:57Z | **Pass**: counts match but 3 small differences from writes after the dump; sign-in by email with two-factor, task, note, file; all files match production's checksums; `media_check` clean; erasure replay dry run (294 logged). Postgres 18. Keyrings were read from the Railway dashboard, so no offline copy of them is proven |

The encryption row needs an answer from Railway itself. If Railway can't
state that volumes and backups are encrypted at rest, record that here.
Application-level encryption of the sensitive columns is tracked separately
(MIP-618 for tokens, MIP-619 for PII).

## 7. Rotating the Postgres and Redis passwords without downtime

Changing a password cuts off **new** logins at once, but connections already
open keep working (tested 2026-10-19: a session opened before `ALTER USER
… PASSWORD` kept running queries after it). The api holds connections for
up to 10 minutes (`CONN_MAX_AGE=600`). Collab keeps an idle pool. Cron
services connect fresh on every run. So a plain password change works for
the open connections and fails every reconnect after it, until each service
has the new value. That's a partial outage, not zero downtime.

Each service reads the password through a reference variable
(`${{Postgres.DATABASE_URL}}`, collab's `${{Postgres.PGPASSWORD}}`,
`${{Redis.REDIS_URL}}`; [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md)).
A new value reaches a service at its next deploy, never at runtime. A
service set to a pasted copy instead of a reference keeps the old value
forever. Check every service's variables for a pasted URL before you start.

### 7.1 Postgres: overlap two logins

The trick is to keep the old login working until every service has moved to
the new one. Tested on Postgres 18: a second login role that switches into
the owner role can alter the owner's tables, as a migration does, and
tables it creates are owned by the owner role, so ownership never splits.

1. **Add a second login** with psql through the TCP proxy (§5: on for the
   length of the rotation, then off). The api image has no psql, so
   `dbshell` over `railway ssh` won't work:
   ```sql
   create role genos_app_2 login password '<new, from openssl rand -hex 32>' in role postgres;
   alter role genos_app_2 set role postgres;
   ```
2. **Move each service to it.** Set the new URL on backend-django and every
   cron service, and `PG_USER` / `PG_PASSWORD` on backend-collab, then
   redeploy them one at a time. The old login is still valid, so a service
   that hasn't moved yet keeps working. The reference variables have to be
   replaced with explicit values for this step, because `${{Postgres.…}}`
   always names the plugin's own user.
3. **Check nothing still uses the old login:**
   ```sql
   select usename, application_name, count(*) from pg_stat_activity
    where datname = current_database() group by 1, 2;
   ```
   Wait 10 minutes after the last redeploy (the api's `CONN_MAX_AGE`), and
   for one run of every cron service.
4. **Rotate the old login's password** (`alter user postgres password …`).
   Nothing is using it now, so this breaks nothing. Then either keep the
   services on the second login (and drop the old one's password next
   time), or repeat steps 2–3 to move back to the reference variables.

If the plugin regenerates its own password from the dashboard instead, that
is a plain password change: do it right after a redeploy of everything that
references it, and expect reconnect failures until the redeploys finish.

The plain change was done once, on 2026-11-21 (MIP-1796), with about two
minutes between the password change and the first redeploy: `ALTER ROLE` ran in a Django shell over `railway ssh` (no TCP proxy
and no psql needed; `SET log_statement = 'none'` first, so the password is
not written to the server log), `POSTGRES_PASSWORD` was set on the Postgres
service with `--skip-deploys` (setting it does not change the role's
password, and a restart of the plugin is downtime), then backend-django,
backend-collab and every cron were redeployed, backend-django first. Nothing
was printed: build the new value in a script, scrub every line the script
prints, and check which variables hold the old and new value with a boolean,
never by showing them.

After the change, hash-compare the variable on EVERY service that connects
(`railway variables --service X --json | jq -r .DATABASE_URL | shasum`, equal
hashes mean equal values): do not assume a service uses a reference. On
2026-11-21 one cron (`reap-stale-agent-runs`) held a pasted copy of the old
URL, kept the old password and failed with an auth error until its variable
was set to `${{backend-django.DATABASE_URL}}` and it was redeployed.

### 7.2 Redis: two passwords at once

Redis 6+ lets one user hold two passwords at once (tested on Redis 7):

```text
ACL SETUSER default >NEW_PASSWORD     # now both work
# redeploy every service with the new REDIS_URL
ACL SETUSER default <OLD_PASSWORD     # now only the new one works
```

The api survives a Redis gap anyway (`IGNORE_EXCEPTIONS`). The exception is
sign-in, which is refused while the throttle cache can't reach Redis
(MIP-724). Use the overlap so sign-in never notices. A password set with
`ACL SETUSER` is lost when Redis restarts unless the plugin persists it. So
afterwards, change the plugin's own password variable to the new value too,
or the next restart brings the old one back.

### 7.3 Record it

Update **Last rotated** in [`SECRETS_INVENTORY.md`](SECRETS_INVENTORY.md).

## 8. Media on object storage: the decision

**Decision (MIP-620): stay on the volume for now. Move to private object
storage with short-lived signed URLs when either trigger below fires.**

- **Triggers:** running a second backend-django replica (a volume attaches
  to one service instance, so a second replica can't see the first one's
  uploads), or media outgrowing the volume.
- **Until then:** the volume is mounted on `backend-django` only, so the commands that delete
  uploaded files run there (`FILE_PURGE.md`), not in a cron container.
- **Why not now:** the volume works with one replica, and §3 backs it up.
  Moving storage changes every upload and download path, so it should land
  with the replica change that needs it, not before.

**What the move has to keep.** The api checks access **per file**
(`media_views.serve_media` → `_may_read_media`). That check is the security
boundary, and a bucket URL must not route around it:

- The bucket is **private**: public access prevention on, no `allUsers`,
  no public listing.
- The api mints a signed URL **after** `_may_read_media` passes, with a
  short expiry (minutes), and answers with a redirect to it. The same
  401/404 rules apply first, so a signed URL never reaches someone the
  check would refuse.
- Public prefixes (`user_profiles/`, `team_profiles/`, `project_profiles/`,
  `gm_profiles/`, `channel_profiles/`, `team_emoji/`) can be served from a
  CDN without signing.
- `serve_media` reads the file from disk (`_serve_static(…, document_root=
  MEDIA_ROOT)`). That's the one place tied to the filesystem. Uploads
  already go through Django's storage API (`FileField`, `default_storage`),
  so `django-storages` replaces those without code changes.
- The forced `Content-Disposition: attachment` has to come along: set it on
  the signed URL (`response-content-disposition`).
- The media backup becomes the bucket's versioning plus a lifecycle rule.
  `media_check` keeps working because it uses the storage API.

### 8.1 The leftover GCS bucket

`genos-platform/infra/gcp/media.tf` created `<project_id>-media`. The GCP
stack was destroyed on 2026-07-30, but the bucket wasn't
(`force_destroy = false`), and it has no `public_access_prevention`. If GCP
isn't coming back, look at what's in it, then delete it:

```bash
gcloud storage ls --recursive gs://<project_id>-media | head
gcloud storage buckets describe gs://<project_id>-media \
  --format='value(iam_configuration.public_access_prevention)'
gcloud storage buckets get-iam-policy gs://<project_id>-media   # allUsers / allAuthenticatedUsers?
gcloud storage rm --recursive gs://<project_id>-media           # deletes the bucket and everything in it
```

If it has to stay, lock it down instead:

```bash
gcloud storage buckets update gs://<project_id>-media --public-access-prevention
```

Then record the outcome in §6.

## 9. Quarterly restore drill

Backups nobody has restored are a hope, not a backup. Once a quarter (first
drill passed 2026-12-11, see §6; next: 2027-03-11), the workspace owner follows
**[`RESTORE_DRILL_CHECKLIST.md`](RESTORE_DRILL_CHECKLIST.md)**. In short:

1. Checks in the dashboard that the backups exist, and how old the newest is.
   **Does not click Restore**: Railway restores a volume backup only into the
   same project and environment, over the live volume's path
   ([Railway: Volume backups](https://docs.railway.com/volumes/backups), read
   2026-11-29).
2. Restores a fresh dump and a copy of the uploads into throwaway containers,
   never over production.
3. Verifies: row counts, sequences and the `yjs_documents` hash, sign-in by
   email, a known task, note and file, `media_check`, and the erasure replay
   dry run.
4. Records RTO and RPO in §6.
5. Deletes the copies.

This proves the data and the keys can be restored. It does **not** prove that
Railway's own backups can: that stays open (§6, "Test restore of a Railway
backup") until point-in-time recovery is decided (checklist §8) or Railway
offers a restore into a separate instance.

If any step fails, file a task and take a dump (§2.2) the same day.
