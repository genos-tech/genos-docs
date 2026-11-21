# Collab orphan sweep: the daily cron (runbook)

**Task:** [#MIP-1823](task:2872). **Code:** [genos-collab #37](https://github.com/genos-tech/genos-collab/pull/37) (entry point), [genos-api #1023](https://github.com/genos-tech/genos-api/pull/1023) (the Railway cron service). Background: genos-collab README, "Orphan sweep".

## What it does

Deleting a note or a task in genos-api does not remove its collaborative document (`yjs_documents`, owned by genos-collab). Those documents pile up until someone runs the sweep by hand. The `collab-orphan-sweep` cron service runs it every day at **04:20 UTC**.

- It is a **dry run** unless the service variable `COLLAB_SWEEP_DELETE` is `1` or `true`. Unset, `0`, `false` or empty: dry run. Any other value: dry run, with a warning in the log.
- Fixed thresholds: a document must be idle for **30 days**, at most **100** deletions per run (a bigger run aborts and deletes nothing), soft-deleted tasks are report-only.
- The log has **counts only**: the same report as `npm run sweep:orphans`. No note or task title, no document content, no document name. Unparseable names are only counted: no shape, masked or not (MIP-1859).
- Exit codes: `0` done, `2` a guard stopped the run (nothing deleted), `1` any other error. A non-zero exit marks the Railway run red.
- It reports each run to genos-api (MIP-1858): `started`, then `succeeded` or `failed` with the exception's type only, through `POST /api/v2/health/cron/collab-orphan-sweep/`, bearer `EXTERNAL_CRON_HEARTBEAT_TOKEN`. A run that stops raises the `cron:collab-orphan-sweep` alert (`cron_missed` after 26 hours without a success; `cron_failed` at once on a red run). The check only looks at crons that already have a heartbeat row: a cron that has **never** reported (variables missing, wrong token) is never alerted, so confirm the first real heartbeat arrived. A heartbeat that cannot be sent is a warning in the log and does not change the run's exit code.

## Before you start

1. Both PRs are merged: genos-collab #37 first, then genos-api #1023. Applying before the collab PR is merged makes the service build from a `main` with no `cron-sweep-orphans.js`, so every run fails red.
2. You have a Railway CLI session linked to the `genos` project, from the genos-api checkout.
3. The heartbeat variables are set (MIP-1858; names only, never print the value): `EXTERNAL_CRON_HEARTBEAT_TOKEN` on `backend-django` and on `collab-orphan-sweep` (the same value), and `DJANGO_BASE_URL` on `collab-orphan-sweep` (the API base, as genos-collab's server uses it). Check with `railway variables --service collab-orphan-sweep --json | jq keys`. Without them the run still passes, and its log says which one is unset, but no heartbeat is sent, and while the cron has never reported no alert can arrive at all. They must also be declared (`preserve()`) in genos-api `.railway/railway.ts`, or the next `railway config apply` deletes them.
4. Nothing in this runbook writes to production data until step 6.

## Step 1: apply the service definition (read the plan first)

```bash
cd genos-api/.railway && npm ci --ignore-scripts && cd ..
railway config plan
```

The plan must show one `Create service collab-orphan-sweep` and **no `Delete` line** (`to destroy: 0`). If it shows anything else, stop and ask: the crons partial owns only the services it declares, so anything else in the plan is a surprise. Then:

```bash
railway config apply
```

`apply` shows the plan again and asks you to confirm. It creates the service **empty**: no variables yet.

## Step 2: set its variables (by reference, never pasted values)

The sweep reads the same Postgres that `backend-collab` uses (one database). Reference its variables:

```bash
railway variables --service collab-orphan-sweep \
  --set "PG_HOST=\${{backend-collab.PG_HOST}}" \
  --set "PG_PORT=\${{backend-collab.PG_PORT}}" \
  --set "PG_DATABASE=\${{backend-collab.PG_DATABASE}}" \
  --set "PG_USER=\${{backend-collab.PG_USER}}" \
  --set "PG_PASSWORD=\${{backend-collab.PG_PASSWORD}}" \
  --set "LOG_FORMAT=json"
```

Do **not** set `COLLAB_SWEEP_DELETE` yet. Check the names only:

```bash
railway variables --service collab-orphan-sweep --json | jq 'keys'
```

Also confirm that `PG_DATABASE` is the database genos-api uses (its `DATABASE_URL` points at the same Postgres). If you are unsure, leave the dry run as the first step: its "examined" and per-family `live` counts show whether the parent tables were found (step 3).

## Step 3: the first run is a dry run

Railway runs no cron on deploy. Two ways to get the first report:

- wait for the next 04:20 UTC run, or
- `railway redeploy --service collab-orphan-sweep --yes` (a cron redeploy runs it once).

Read the log:

```bash
railway logs --service collab-orphan-sweep
```

You should see `[collab] sweep:orphans mode: dry-run (nothing is deleted)` and then `sweep:orphans cron finished ok (mode=dry-run)`.

## Step 4: read the counts

| Line | What to check |
| --- | --- |
| `yjs_documents rows examined: N` | Roughly the number of notes and tasks with a document. Zero or tiny: wrong database, stop. |
| `my-note:<id>  total=…`, `task-note:<id>`, `chat-note:<id>`, `task-body:<id>` | Each family's `live` count should match your real notes and tasks. A family with `live` near zero where you have data is a wrong-database sign. |
| `orphan_parent_missing: n  <- deletable` | The documents that would be deleted. |
| `deletable ids: a..b` | The id range. Compare it with ids you know were deleted. |
| `unparseable names (kept, never deleted): n` | Should be 0. Anything else: note the count and ask before going further. |
| `would delete: n` | Must be **at most 100** (the guard). Above 100, the scheduled run aborts with exit 2 and deletes nothing. |

If the counts look right, the sweep is ready. If anything looks wrong, do not switch to delete: say so in [#MIP-1823](task:2872) and stop.

## Step 5: before you switch to delete

- **Take a backup or confirm point-in-time recovery** for the Postgres (see [`BACKUP_RESTORE.md`](BACKUP_RESTORE.md)). A deleted document, comment threads included, cannot be rebuilt from the app.
- Decide that you accept the deletions the last dry run listed. The dry run is the last check; the second pass in the code only confirms the same set.

## Step 6: switch to delete

```bash
railway variables --service collab-orphan-sweep --set "COLLAB_SWEEP_DELETE=1"
```

The next run (or a `railway redeploy --service collab-orphan-sweep --yes`) deletes. Read the `deleted: n` line in the log and compare it with the dry run's `would delete`. They can differ when documents change in between; a larger `deleted` than `would delete` is a bug, so stop and report it.

## Rollback

- **Stop future deletes:** `railway variables --service collab-orphan-sweep --set "COLLAB_SWEEP_DELETE=0"`. The next run is a dry run again.
- **Stop the cron entirely:** pause or remove `collab-orphan-sweep` in the Railway dashboard. Prefer the variable: it keeps the daily report.
- **Undo deletions:** rollback does not restore documents. Only a backup restore does ([`BACKUP_RESTORE.md`](BACKUP_RESTORE.md)).
- **Undo the service:** remove the `collab-orphan-sweep` block from genos-api `.railway/railway.ts`, `railway config plan` (expect `Delete service collab-orphan-sweep` only), then `railway config apply`. Read the plan for any other `Delete` line before you apply.

## Watch it

- Railway run history for `collab-orphan-sweep`: a red run is an error or a guard abort (the message says which).
- A red run, or no successful run for 26 hours after the first heartbeat (a cron that has never reported is not checked), opens `cron:collab-orphan-sweep` in the ops alert email, as for the other crons. Railway's run history still shows each run's log.

## Where the code is

- `cron-sweep-orphans.js` (entry point, the switch, the log), tested in `cron-sweep-orphans.test.js`.
- `orphanSweep.js` (the sweep and its guards), the same code as `npm run sweep:orphans`.
- The service: genos-api `.railway/railway.ts`, the `crons` partial (`collabOrphanSweep`).
